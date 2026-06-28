//
//  MockVehicleServiceTests.swift
//  OpenLaneTests
//
//  Integration check on the real service (loads the bundled vehicles.json
//  via the host app). Verifies the upcoming-lot normalization invariant.
//

import Testing
@testable import OpenLane

@Suite struct MockVehicleServiceTests {
    @Test func fetch_loadsInventory_andUpcomingLotsHaveNoBids() async throws {
        let vehicles = try await MockVehicleService.shared.fetchVehicles()

        #expect(vehicles.isEmpty == false)

        // An auction that hasn't opened can't have bids — the service resets them.
        for vehicle in vehicles where vehicle.auctionStatus == .upcoming {
            #expect(vehicle.currentBid == nil)
            #expect(vehicle.bidCount == 0)
        }
    }
}
