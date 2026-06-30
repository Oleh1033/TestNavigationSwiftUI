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
        let service = MockVehicleService(clock: ImmediateClock())
        let vehicles = try await service.fetchVehicles()

        #expect(vehicles.isEmpty == false)

        for vehicle in vehicles where vehicle.auctionStatus == .upcoming {
            #expect(vehicle.currentBid == nil)
            #expect(vehicle.bidCount == 0)
        }
    }
}
