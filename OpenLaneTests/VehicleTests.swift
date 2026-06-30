//
//  VehicleTests.swift
//  OpenLaneTests
//
//  Pricing, reserve and buy-now logic on the model.
//

import Testing
@testable import OpenLane

@Suite struct VehicleTests {

    @Test func effectivePrice_usesStartingBid_whenNoBids() {
        #expect(Vehicle.make(startingBid: 1_000, currentBid: nil).effectivePrice == 1_000)
    }

    @Test func effectivePrice_usesCurrentBid_whenBidExists() {
        #expect(Vehicle.make(startingBid: 1_000, currentBid: 1_500).effectivePrice == 1_500)
    }

    @Test func reserveState_met_whenBidReachesReserve() {
        let v = Vehicle.make(startingBid: 1_000, reservePrice: 2_000, currentBid: 2_000, bidCount: 3)
        #expect(v.reserveState(at: TestDates.testAnchor) == .met)
    }

    @Test func reserveState_hidden_beforeAnyBid() {
        let v = Vehicle.make(auctionStart: TestDates.upcoming, reservePrice: 5_000, currentBid: nil, bidCount: 0)
        #expect(v.reserveState(at: TestDates.testAnchor) == nil)
    }

    @Test func reserveState_notMet_whenBelowWithBids() {
        let v = Vehicle.make(auctionStart: TestDates.upcoming, reservePrice: 5_000, currentBid: 3_000, bidCount: 2)
        #expect(v.reserveState(at: TestDates.testAnchor) == .notMet)
    }

    @Test func reserveState_notMetClosed_whenEndedBelowReserve() {
        let v = Vehicle.make(auctionStart: TestDates.closed, reservePrice: 5_000, currentBid: 3_000, bidCount: 2)
        #expect(v.reserveState(at: TestDates.testAnchor) == .notMetClosed)
    }

    @Test func buyNow_unavailableOnClosedAuction() {
        let v = Vehicle.make(auctionStart: TestDates.closed, startingBid: 1_000, buyNowPrice: 9_000)
        #expect(v.isBuyNowAvailable(at: TestDates.testAnchor) == false)
    }

    @Test func buyNow_availableOnUpcomingWhenAbovePrice() {
        let v = Vehicle.make(auctionStart: TestDates.upcoming, startingBid: 1_000, buyNowPrice: 9_000)
        #expect(v.isBuyNowAvailable(at: TestDates.testAnchor) == true)
    }
}
