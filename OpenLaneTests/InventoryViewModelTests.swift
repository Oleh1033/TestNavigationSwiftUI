//
//  InventoryViewModelTests.swift
//  OpenLaneTests
//
//  Loading, filtering and sorting of the inventory list.
//

import Foundation
import Testing
@testable import OpenLane

@MainActor
@Suite struct InventoryViewModelTests {
    @Test func loadVehicles_success_populatesAndClearsLoading() async {
        let fake = FakeVehicleService(fetch: .success([.make(make: "Mazda"), .make(make: "Honda")]))
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)

        await vm.loadVehicles()

        #expect(vm.vehicles.count == 2)
        #expect(vm.isLoading == false)
        #expect(vm.errorMessage == nil)
    }

    @Test func loadVehicles_failure_setsErrorMessage() async {
        let fake = FakeVehicleService(fetch: .failure(.jsonFileNotFound))
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)

        await vm.loadVehicles()

        #expect(vm.errorMessage != nil)
        #expect(vm.isLoading == false)
    }

    @Test func loadVehicles_cancellation_isIgnored() async {
        let fake = FakeVehicleService(fetch: .cancelled)
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)

        await vm.loadVehicles()

        #expect(vm.errorMessage == nil)
        #expect(vm.isLoading == false)
    }

    @Test func search_filtersByMake() async {
        let fake = FakeVehicleService(fetch: .success([.make(make: "Mazda"), .make(make: "Honda")]))
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)
        await vm.loadVehicles()

        vm.searchText = "honda"

        #expect(vm.filteredVehicles.count == 1)
        #expect(vm.filteredVehicles.first?.make == "Honda")
    }

    @Test func statusFilter_keepsOnlyMatchingStatus() async {
        let fake = FakeVehicleService(fetch: .success([
            .make(auctionStart: TestDates.upcoming),
            .make(auctionStart: TestDates.closed)
        ]))
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)
        await vm.loadVehicles()

        vm.selectedStatusFilter = .closed

        #expect(vm.filteredVehicles.count == 1)
        #expect(vm.filteredVehicles.first?.auctionStatus == .closed)
    }

    @Test func sort_lowestPrice_ordersAscending() async {
        let fake = FakeVehicleService(fetch: .success([
            .make(startingBid: 5_000),
            .make(startingBid: 1_000),
            .make(startingBid: 3_000)
        ]))
        let vm = InventoryViewModel(activity: BidActivityStore(), service: fake)
        await vm.loadVehicles()

        vm.sortOption = .lowestPrice

        #expect(vm.filteredVehicles.map(\.effectivePrice) == [1_000, 3_000, 5_000])
    }

    @Test func toggleFavorite_throughViewModel_updatesState() {
        let vm = InventoryViewModel(activity: BidActivityStore(), service: FakeVehicleService())
        let id = UUID()
        #expect(vm.isFavorite(id) == false)

        vm.toggleFavorite(id)

        #expect(vm.isFavorite(id) == true)
        #expect(vm.favoritesCount == 1)
    }
}
