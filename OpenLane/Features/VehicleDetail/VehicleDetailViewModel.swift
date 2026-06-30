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

    // MARK: - Stored Properties

    private let service: any VehicleServiceProtocol
    private let activity: any BidActivityProtocol
    private var updateVehicleTask: Task<Void, Never>?

    var vehicle: Vehicle
    var bidAmountText: String = ""
    var isPlacingBid: Bool = false
    var bidErrorMessage: String? = nil
    var showSuccessMessage: Bool = false

    // MARK: - Computed Properties

    var minimumBid: Int {
        vehicle.effectivePrice + AuctionRules.minimumBidIncrement
    }

    var isFavorite: Bool {
        activity.isFavorite(vehicle.id)
    }

    var participation: BidParticipation? {
        activity.participation(for: vehicle)
    }

    // MARK: - Init

    init(vehicle: Vehicle, activity: any BidActivityProtocol, service: any VehicleServiceProtocol) {
        self.vehicle = vehicle
        self.activity = activity
        self.service = service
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

    // MARK: - Functions

    func toggleFavorite() {
        activity.toggleFavorite(vehicle.id)
    }

    @discardableResult
    func placeBid() async -> Bool {
        guard let amount = Int(bidAmountText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            bidErrorMessage = String(localized: "Please enter a valid whole number for your bid.")
            return false
        }

        guard amount >= minimumBid else {
            bidErrorMessage = String(localized: "Your bid must be at least \(vehicle.formattedPrice(minimumBid)).")
            return false
        }

        return await submit(amount: amount)
    }

    @discardableResult
    func buyNow() async -> Bool {
        guard vehicle.buyNowPrice != nil else { return false }
        return await withBidState {
            let updated = try await self.service.buyNow(vehicleId: self.vehicle.id)
            self.activity.recordPurchase(vehicleId: updated.id, amount: updated.currentBid ?? 0)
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
            let updated = try await self.service.placeBid(vehicleId: self.vehicle.id, amount: amount)
            self.bidAmountText = String(amount + AuctionRules.minimumBidIncrement)
            self.activity.recordBid(vehicleId: updated.id, amount: updated.currentBid ?? amount)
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
