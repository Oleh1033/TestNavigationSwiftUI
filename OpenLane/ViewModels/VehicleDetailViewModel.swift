//
//  VehicleDetailViewModel.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation
import Observation

@Observable
@MainActor
public final class VehicleDetailViewModel {
    private let service: VehicleServiceProtocol

    public var vehicle: Vehicle
    public var bidAmountText: String = ""
    public var isPlacingBid: Bool = false
    public var bidErrorMessage: String? = nil
    public var showSuccessMessage: Bool = false

    public init(vehicle: Vehicle, service: VehicleServiceProtocol? = nil) {
        self.vehicle = vehicle
        self.service = service ?? MockVehicleService.shared
        // Suggest a starting default bid amount (+ $100 increment from current price)
        let currentHighest = vehicle.currentBid ?? vehicle.startingBid
        self.bidAmountText = String(currentHighest + 100)
    }

    // MARK: - Actions

    public func placeBid(onSuccess: @escaping (Vehicle) -> Void) async {
        guard let amount = Int(bidAmountText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            bidErrorMessage = "Please enter a valid whole number for your bid."
            return
        }

        let currentHighest = vehicle.currentBid ?? vehicle.startingBid
        guard amount > currentHighest else {
            bidErrorMessage = "Your bid must be higher than the current price of $\(currentHighest.formatted())."
            return
        }

        isPlacingBid = true
        bidErrorMessage = nil
        showSuccessMessage = false

        do {
            let updatedVehicle = try await service.placeBid(vehicleId: vehicle.id, amount: amount)
            self.vehicle = updatedVehicle
            self.showSuccessMessage = true
            self.bidAmountText = String(amount + 100) // update suggestion for next bid
            onSuccess(updatedVehicle)
        } catch let error as VehicleServiceError {
            self.bidErrorMessage = error.localizedDescription
        } catch {
            self.bidErrorMessage = error.localizedDescription
        }

        isPlacingBid = false
    }

    public func incrementBid(by increment: Int) {
        let currentAmount = Int(bidAmountText) ?? (vehicle.currentBid ?? vehicle.startingBid)
        bidAmountText = String(currentAmount + increment)
    }
}
