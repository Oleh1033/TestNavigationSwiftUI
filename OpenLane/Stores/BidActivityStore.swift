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
public final class BidActivityStore {
    public enum Participation: Equatable {
        case highBid(Int)   // my bid is currently the top bid
        case outbid(Int)    // someone bid higher than my bid
        case purchased      // I bought the vehicle outright (Buy Now)
    }

    public private(set) var myBids: [UUID: Int] = [:]
    public private(set) var purchased: Set<UUID> = []
    public private(set) var favorites: Set<UUID> = []

    public init() {}

    // MARK: - Bidding activity

    public func recordBid(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
    }

    public func recordPurchase(vehicleId: UUID, amount: Int) {
        myBids[vehicleId] = amount
        purchased.insert(vehicleId)
    }

    /// Buyer-facing status for a lot, or `nil` if the user hasn't engaged with it.
    public func participation(for vehicle: Vehicle) -> Participation? {
        if purchased.contains(vehicle.id) { return .purchased }
        guard let mine = myBids[vehicle.id] else { return nil }
        let market = vehicle.currentBid ?? vehicle.startingBid
        return market > mine ? .outbid(mine) : .highBid(mine)
    }

    public var activeBidCount: Int { myBids.count }

    // MARK: - Favorites / Watchlist

    public func isFavorite(_ id: UUID) -> Bool {
        favorites.contains(id)
    }

    public func toggleFavorite(_ id: UUID) {
        if favorites.contains(id) {
            favorites.remove(id)
        } else {
            favorites.insert(id)
        }
    }

    public var favoritesCount: Int { favorites.count }
}
