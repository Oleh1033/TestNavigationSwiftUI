//
//  InventoryViewModel.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation
import Observation

@Observable
@MainActor
final class InventoryViewModel {
    enum SortOption: CaseIterable, Identifiable {
        case endingSoonest
        case lowestPrice
        case highestPrice
        case lowestMileage

        var id: Self { self }

        var displayName: String {
            switch self {
            case .endingSoonest: return String(localized: "Ending soonest")
            case .lowestPrice:   return String(localized: "Lowest price")
            case .highestPrice:  return String(localized: "Highest price")
            case .lowestMileage: return String(localized: "Lowest mileage")
            }
        }
    }

    private let service: any VehicleServiceProtocol
    private let activity: any BidActivityStoring
    private var updateVehicleTask: Task<Void, Never>?

    private(set) var vehicles: [Vehicle] = []
    var searchText: String = ""
    private(set) var selectedMakeFilter: String?
    private(set) var selectedBodyStyleFilter: String?
    private(set) var selectedStatusFilter: AuctionStatus?
    private(set) var sortOption: SortOption = .endingSoonest
    private(set) var showSavedOnly: Bool = false
    private(set) var isLoading: Bool = false
    private(set) var errorMessage: String?
    private(set) var availableMakes: [String] = []
    private(set) var availableBodyStyles: [String] = []

    init(activity: any BidActivityStoring, service: any VehicleServiceProtocol) {
        self.activity = activity
        self.service = service
        
        self.updateVehicleTask = Task { [weak self] in
            let stream = service.vehicleUpdates
            for await updatedVehicle in stream {
                guard let self = self else { break }
                self.updateVehicle(updatedVehicle)
            }
        }
    }

    isolated deinit {
        updateVehicleTask?.cancel()
    }

    /// Builds the detail view model for a lot, injecting the same service and
    /// activity store this list uses — so the view never has to touch them.
    func makeDetailViewModel(for vehicle: Vehicle) -> VehicleDetailViewModel {
        VehicleDetailViewModel(vehicle: vehicle, activity: activity, service: service)
    }

    // MARK: - Activity (favorites / my-bid state)
    // Views go through these instead of touching the store directly, so when
    // favoriting later needs a network call it becomes a localized change here.

    func isFavorite(_ id: UUID) -> Bool {
        activity.isFavorite(id)
    }

    func toggleFavorite(_ id: UUID) {
        activity.toggleFavorite(id)
    }

    var favoritesCount: Int {
        activity.favoritesCount
    }

    func participation(for vehicle: Vehicle) -> BidParticipation? {
        activity.participation(for: vehicle)
    }

    // MARK: - Filter Actions

    func statusFilterSelected(_ status: AuctionStatus?) {
        selectedStatusFilter = status
    }

    func makeFilterSelected(_ make: String?) {
        selectedMakeFilter = make
    }

    func bodyStyleFilterSelected(_ style: String?) {
        selectedBodyStyleFilter = style
    }

    func savedOnlyToggled() {
        showSavedOnly.toggle()
    }

    func sortOptionSelected(_ option: SortOption) {
        sortOption = option
    }

    // MARK: - Actions

    func loadVehicles() async {
        isLoading = true
        errorMessage = nil
        do {
            let loaded = try await service.fetchVehicles()
            self.vehicles = loaded
            self.availableMakes = Array(Set(loaded.map { $0.make })).sorted()
            self.availableBodyStyles = Array(Set(loaded.map { $0.bodyStyle.capitalized })).sorted()
        } catch is CancellationError {
            // The task was cancelled (e.g. the view disappeared) — not a real
            // failure, so don't surface it to the user.
            isLoading = false
            return
        } catch {
            self.errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Filtering Logic

    var filteredVehicles: [Vehicle] {
        vehicles.filter { vehicle in
            if !searchText.isEmpty {
                let q = searchText.lowercased()
                let matches = vehicle.make.lowercased().contains(q)
                    || vehicle.model.lowercased().contains(q)
                    || String(vehicle.year).contains(q)
                    || vehicle.trim.lowercased().contains(q)
                    || vehicle.bodyStyle.lowercased().contains(q)
                    || vehicle.vin.lowercased().contains(q)
                if !matches { return false }
            }

            if let make = selectedMakeFilter, vehicle.make != make { return false }
            if let style = selectedBodyStyleFilter, vehicle.bodyStyle.lowercased() != style.lowercased() { return false }
            if let status = selectedStatusFilter, vehicle.auctionStatus != status { return false }
            if showSavedOnly, !activity.isFavorite(vehicle.id) { return false }

            return true
        }
        .sorted(by: isOrderedBefore)
    }

    var filtersAreActive: Bool {
        selectedMakeFilter != nil ||
        selectedBodyStyleFilter != nil ||
        selectedStatusFilter != nil ||
        showSavedOnly ||
        !searchText.isEmpty
    }

    func clearFilters() {
        selectedMakeFilter = nil
        selectedBodyStyleFilter = nil
        selectedStatusFilter = nil
        showSavedOnly = false
        searchText = ""
    }

    /// Sort comparator. "Ending soonest" groups live lots first (nearest end),
    /// then upcoming (nearest start), then closed — which reads more naturally
    /// than sorting purely by a raw end timestamp that buries live lots under
    /// already-ended ones.
    private func isOrderedBefore(_ a: Vehicle, _ b: Vehicle) -> Bool {
        switch sortOption {
        case .endingSoonest:
            return sortKey(a) < sortKey(b)
        case .lowestPrice:
            return a.effectivePrice < b.effectivePrice
        case .highestPrice:
            return a.effectivePrice > b.effectivePrice
        case .lowestMileage:
            return a.odometerKm < b.odometerKm
        }
    }

    private func sortKey(_ vehicle: Vehicle) -> (Int, TimeInterval) {
        switch vehicle.auctionStatus {
        case .live:
            return (0, vehicle.auctionEndDate.timeIntervalSinceReferenceDate)
        case .upcoming:
            return (1, vehicle.auctionStartDate.timeIntervalSinceReferenceDate)
        case .closed:
            // Most recently ended first.
            return (2, -vehicle.auctionEndDate.timeIntervalSinceReferenceDate)
        }
    }

    private func updateVehicle(_ updatedVehicle: Vehicle) {
        if let index = vehicles.firstIndex(where: { $0.id == updatedVehicle.id }) {
            vehicles[index] = updatedVehicle
        }
    }
}
