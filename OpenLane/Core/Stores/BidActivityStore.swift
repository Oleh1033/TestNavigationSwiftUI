//
//  BidActivityStore.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation
import Observation

/// Session-only record of *the current user's* activity: which lots they've bid
/// on, what they bid, what they bought, and what they've saved. This is kept
/// separate from the inventory (the market state lives in the service) because
/// the inventory alone can't tell "a bid exists" from "I placed it".
///
/// In this prototype there are no competing bidders, so a placed bid is always
/// the top bid; the `.outbid` case is derived defensively but won't occur until
/// a real (or simulated) market exists.
@Observable
@MainActor
final class BidActivityStore: BidActivityProtocol {
    private(set) var myBids: [UUID: Int] = [:]
    private(set) var purchased: Set<UUID> = []
    private(set) var favorites: Set<UUID> = []

    init() {}

    // MARK: - Bidding activity

    func recordBid(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
    }

    func recordPurchase(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
        purchased.insert(vehicleId)
    }

    /// Buyer-facing status for a lot, or `nil` if the user hasn't engaged with it.
    func participation(for vehicle: Vehicle) -> BidParticipation? {
        if purchased.contains(vehicle.id) { return .purchased }
        guard let mine = myBids[vehicle.id] else { return nil }
        let market = vehicle.currentBid ?? vehicle.startingBid
        return market > mine ? .outbid(mine) : .highBid(mine)
    }

    var activeBidCount: Int { myBids.count }

    // MARK: - Favorites / Watchlist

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

    var favoritesCount: Int { favorites.count }
}
