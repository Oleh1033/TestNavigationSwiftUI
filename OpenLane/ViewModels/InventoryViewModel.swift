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
    enum SortOption: String, CaseIterable, Identifiable {
        case endingSoonest = "Ending soonest"
        case lowestPrice = "Lowest price"
        case highestPrice = "Highest price"
        case lowestMileage = "Lowest mileage"
        var id: String { rawValue }
    }

    private let service: VehicleServiceProtocol
    private let activity: any BidActivityStoring
    private var updateVehicleTask: Task<Void, Never>?

    var vehicles: [Vehicle] = []
    var searchText: String = ""
    var selectedMakeFilter: String? = nil
    var selectedBodyStyleFilter: String? = nil
    var selectedStatusFilter: AuctionStatus? = nil
    var sortOption: SortOption = .endingSoonest
    var showSavedOnly: Bool = false
    var isLoading: Bool = false
    var errorMessage: String? = nil

    init(activity: any BidActivityStoring, service: VehicleServiceProtocol) {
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

    // MARK: - Actions

    func loadVehicles() async {
        isLoading = true
        errorMessage = nil
        do {
            self.vehicles = try await service.fetchVehicles()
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
            // Search text filter
            if !searchText.isEmpty {
                let query = searchText.lowercased()
                let matchesSearch = vehicle.make.lowercased().contains(query) ||
                    vehicle.model.lowercased().contains(query) ||
                    String(vehicle.year).contains(query) ||
                    vehicle.trim.lowercased().contains(query) ||
                    vehicle.bodyStyle.lowercased().contains(query) ||
                    vehicle.vin.lowercased().contains(query)
                
                guard matchesSearch else { return false }
            }

            // Make filter
            if let selectedMake = selectedMakeFilter {
                guard vehicle.make == selectedMake else { return false }
            }

            // Body style filter
            if let selectedBodyStyle = selectedBodyStyleFilter {
                guard vehicle.bodyStyle.lowercased() == selectedBodyStyle.lowercased() else { return false }
            }

            // Status filter
            if let selectedStatus = selectedStatusFilter {
                guard vehicle.auctionStatus == selectedStatus else { return false }
            }

            // Saved / watchlist filter
            if showSavedOnly {
                guard activity.isFavorite(vehicle.id) else { return false }
            }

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

    // MARK: - Metadata for Filter UI Options

    var availableMakes: [String] {
        Array(Set(vehicles.map { $0.make })).sorted()
    }

    var availableBodyStyles: [String] {
        Array(Set(vehicles.map { $0.bodyStyle.capitalized })).sorted()
    }

    /// Update a specific vehicle in the list if its bid has changed
    func updateVehicle(_ updatedVehicle: Vehicle) {
        if let index = vehicles.firstIndex(where: { $0.id == updatedVehicle.id }) {
            vehicles[index] = updatedVehicle
        }
    }
}
