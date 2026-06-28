//
//  BidActivityStoring.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation
import Observation

/// The user's standing on a lot they've engaged with.
public enum BidParticipation: Equatable {
    case highBid(Int)   // my bid is currently the top bid
    case outbid(Int)    // someone bid higher than my bid
    case purchased      // I bought the vehicle outright (Buy Now)
}

/// Abstraction over the session activity store. View models depend on this
/// rather than the concrete type, so a richer implementation (e.g. one backed
/// by persistence or a network repository) can be swapped in later.
///
/// Constrained to `Observable` because the conformer must drive SwiftUI updates
/// when activity changes; `@MainActor` because it is UI-facing state.
@MainActor
public protocol BidActivityStoring: AnyObject, Observable {
    func recordBid(vehicleId: UUID, amount: Int)
    func recordPurchase(vehicleId: UUID, amount: Int)
    func participation(for vehicle: Vehicle) -> BidParticipation?

    func isFavorite(_ id: UUID) -> Bool
    func toggleFavorite(_ id: UUID)
    var favoritesCount: Int { get }
}
