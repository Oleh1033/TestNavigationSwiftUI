//
//  BidActivityStoreTests.swift
//  OpenLaneTests
//
//  Session activity: my bids, purchases, favorites.
//

import Foundation
import Testing
@testable import OpenLane

@MainActor
@Suite struct BidActivityStoreTests {
    let store = BidActivityStore()

    @Test func recordBid_yieldsHighBid() {
        let vehicle = Vehicle.make(startingBid: 1_000, currentBid: 1_500)
        store.recordBid(vehicleId: vehicle.id, amount: 1_500)
        #expect(store.participation(for: vehicle) == .highBid(1_500))
    }

    @Test func recordPurchase_yieldsPurchased() {
        let vehicle = Vehicle.make()
        store.recordPurchase(vehicleId: vehicle.id, amount: 9_000)
        #expect(store.participation(for: vehicle) == .purchased)
    }

    @Test func participation_nilWhenUntouched() {
        #expect(store.participation(for: .make()) == nil)
    }

    @Test func toggleFavorite_addsFavorite() {
        let id = UUID()
        store.toggleFavorite(id)
        #expect(store.isFavorite(id) == true)
        #expect(store.favoritesCount == 1)
    }

    @Test func toggleFavorite_removesFavorite() {
        let id = UUID()
        store.toggleFavorite(id)
        store.toggleFavorite(id)
        #expect(store.isFavorite(id) == false)
        #expect(store.favoritesCount == 0)
    }
}
