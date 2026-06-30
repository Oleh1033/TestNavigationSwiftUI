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
final class VehicleDetailViewModel {
    private let service: any VehicleServiceProtocol
    private let activity: any BidActivityStoring
    private var updateVehicleTask: Task<Void, Never>?

    var vehicle: Vehicle
    var bidAmountText: String = ""
    var isPlacingBid: Bool = false
    var bidErrorMessage: String? = nil
    var showSuccessMessage: Bool = false
    
    init(vehicle: Vehicle, activity: any BidActivityStoring, service: any VehicleServiceProtocol) {
        self.vehicle = vehicle
        self.activity = activity
        self.service = service
        // Suggest a starting default bid one increment above the current price.
        self.bidAmountText = String(vehicle.effectivePrice + AuctionRules.minimumBidIncrement)
        
        self.updateVehicleTask = Task { [weak self] in
            let stream = service.vehicleUpdates
            for await updatedVehicle in stream {
                guard let self = self else { break }
                if updatedVehicle.id == self.vehicle.id {
                    self.vehicle = updatedVehicle
                }
            }
        }
    }

    isolated deinit {
        updateVehicleTask?.cancel()
    }

    // MARK: - Derived UI State

    /// The lowest amount the service will accept right now.
    var minimumBid: Int {
        vehicle.effectivePrice + AuctionRules.minimumBidIncrement
    }

    var isFavorite: Bool {
        activity.isFavorite(vehicle.id)
    }

    func toggleFavorite() {
        activity.toggleFavorite(vehicle.id)
    }

    var participation: BidParticipation? {
        activity.participation(for: vehicle)
    }

    // MARK: - Actions

    /// Places the bid currently entered in `bidAmountText`.
    /// - Returns: `true` when the bid was accepted by the service.
    @discardableResult
    func placeBid() async -> Bool {
        guard let amount = Int(bidAmountText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            bidErrorMessage = "Please enter a valid whole number for your bid."
            return false
        }

        guard amount >= minimumBid else {
            bidErrorMessage = "Your bid must be at least \(vehicle.formattedPrice(minimumBid))."
            return false
        }

        return await submit(amount: amount)
    }

    /// Buys the vehicle outright at its Buy Now price (allowed pre-sale too).
    @discardableResult
    func buyNow() async -> Bool {
        guard vehicle.buyNowPrice != nil else { return false }
        return await withBidState {
            let updated = try await service.buyNow(vehicleId: vehicle.id)
            activity.recordPurchase(vehicleId: updated.id, amount: updated.currentBid ?? 0)
            return updated
        }
    }

    func incrementBid(by increment: Int) {
        let currentAmount = Int(bidAmountText) ?? vehicle.effectivePrice
        bidAmountText = String(currentAmount + increment)
    }

    // MARK: - Private

    private func submit(amount: Int) async -> Bool {
        await withBidState {
            let updated = try await service.placeBid(vehicleId: vehicle.id, amount: amount)
            self.bidAmountText = String(amount + AuctionRules.minimumBidIncrement)
            activity.recordBid(vehicleId: updated.id, amount: updated.currentBid ?? amount)
            return updated
        }
    }

    private func withBidState(_ work: () async throws -> Vehicle) async -> Bool {
        isPlacingBid = true
        bidErrorMessage = nil
        showSuccessMessage = false
        defer { isPlacingBid = false }
        do {
            self.vehicle = try await work()
            self.showSuccessMessage = true
            return true
        } catch {
            self.bidErrorMessage = error.localizedDescription
            return false
        }
    }
}
