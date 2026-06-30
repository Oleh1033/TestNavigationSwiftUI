//
//  BidActivityStore.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation
import Observation

@Observable
@MainActor
final class BidActivityStore: BidActivityProtocol {

    // MARK: - Stored Properties

    private(set) var myBids: [UUID: Int] = [:]
    private(set) var purchased: Set<UUID> = []
    private(set) var favorites: Set<UUID> = []

    // MARK: - Computed Properties

    var activeBidCount: Int { myBids.count }
    var favoritesCount: Int { favorites.count }

    // MARK: - Init

    init() {}

    // MARK: - Functions

    func recordBid(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
    }

    func recordPurchase(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
        purchased.insert(vehicleId)
    }

    func participation(for vehicle: Vehicle) -> BidParticipation? {
        if purchased.contains(vehicle.id) { return .purchased }
        guard let mine = myBids[vehicle.id] else { return nil }
        let market = vehicle.currentBid ?? vehicle.startingBid
        return market > mine ? .outbid(mine) : .highBid(mine)
    }

    func isFavorite(_ id: UUID) -> Bool {
        favorites.contains(id)
    }

    func toggleFavorite(_ id: UUID) {
        if favorites.contains(id) {
            favorites.remove(id)
        } else {
            favorites.insert(id)
        }
    }
}
