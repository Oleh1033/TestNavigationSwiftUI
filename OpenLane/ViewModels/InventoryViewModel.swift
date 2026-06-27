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
public final class InventoryViewModel {
    private let service: VehicleServiceProtocol

    public var vehicles: [Vehicle] = []
    public var searchText: String = ""
    public var selectedMakeFilter: String? = nil
    public var selectedBodyStyleFilter: String? = nil
    public var selectedStatusFilter: AuctionStatus? = nil
    public var isLoading: Bool = false
    public var errorMessage: String? = nil

    public init(service: VehicleServiceProtocol? = nil) {
        self.service = service ?? MockVehicleService.shared
    }

    // MARK: - Actions

    public func loadVehicles() async {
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

    public var filteredVehicles: [Vehicle] {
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

            return true
        }
    }

    // MARK: - Metadata for Filter UI Options

    public var availableMakes: [String] {
        Array(Set(vehicles.map { $0.make })).sorted()
    }

    public var availableBodyStyles: [String] {
        Array(Set(vehicles.map { $0.bodyStyle.capitalized })).sorted()
    }

    /// Update a specific vehicle in the list if its bid has changed
    public func updateVehicle(_ updatedVehicle: Vehicle) {
        if let index = vehicles.firstIndex(where: { $0.id == updatedVehicle.id }) {
            vehicles[index] = updatedVehicle
        }
    }
}
