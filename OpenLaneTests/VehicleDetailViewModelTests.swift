//
//  VehicleDetailViewModelTests.swift
//  OpenLaneTests
//
//  Bidding / buy-now flow, validation, and activity recording.
//

import Testing
@testable import OpenLane

@MainActor
@Suite struct VehicleDetailViewModelTests {
    @Test func placeBid_belowMinimum_failsWithoutCallingService() async {
        let store = BidActivityStore()
        let fake = FakeVehicleService()
        let vm = VehicleDetailViewModel(vehicle: .make(startingBid: 10_000, currentBid: nil),
                                        activity: store, service: fake)
        vm.bidAmountText = "10050" // below the 10_100 minimum

        let accepted = await vm.placeBid()

        #expect(accepted == false)
        #expect(vm.bidErrorMessage != nil)
        #expect(await fake.placeBidCalls == 0)
    }

    @Test func placeBid_valid_updatesVehicleAndRecordsHighBid() async {
        let store = BidActivityStore()
        let vehicle = Vehicle.make(startingBid: 10_000)
        let updated = Vehicle.make(id: vehicle.id, startingBid: 10_000, currentBid: 10_100, bidCount: 1)
        let fake = FakeVehicleService(bid: .success(updated))
        let vm = VehicleDetailViewModel(vehicle: vehicle, activity: store, service: fake)
        vm.bidAmountText = "10100"

        let accepted = await vm.placeBid()

        #expect(accepted == true)
        #expect(vm.vehicle.currentBid == 10_100)
        #expect(vm.showSuccessMessage == true)
        #expect(store.participation(for: vm.vehicle) == .highBid(10_100))
        #expect(await fake.placeBidCalls == 1)
    }

    @Test func placeBid_serviceError_setsMessage() async {
        let store = BidActivityStore()
        let fake = FakeVehicleService(bid: .failure(.auctionNotActive))
        let vm = VehicleDetailViewModel(vehicle: .make(startingBid: 10_000),
                                        activity: store, service: fake)
        vm.bidAmountText = "10100"

        let accepted = await vm.placeBid()

        #expect(accepted == false)
        #expect(vm.bidErrorMessage != nil)
    }

    @Test func buyNow_recordsPurchase() async {
        let store = BidActivityStore()
        let vehicle = Vehicle.make(startingBid: 10_000, buyNowPrice: 20_000)
        let updated = Vehicle.make(id: vehicle.id, startingBid: 10_000,
                                   buyNowPrice: 20_000, currentBid: 20_000, bidCount: 1)
        let fake = FakeVehicleService(bid: .success(updated))
        let vm = VehicleDetailViewModel(vehicle: vehicle, activity: store, service: fake)

        let accepted = await vm.buyNow()

        #expect(accepted == true)
        #expect(store.participation(for: vm.vehicle) == .purchased)
        #expect(await fake.buyNowCalls == 1)
    }

    @Test func incrementBid_addsToCurrentText() {
        let vm = VehicleDetailViewModel(vehicle: .make(startingBid: 10_000),
                                        activity: BidActivityStore(),
                                        service: FakeVehicleService())
        vm.bidAmountText = "10000"
        vm.incrementBid(by: 500)
        #expect(vm.bidAmountText == "10500")
    }
}
