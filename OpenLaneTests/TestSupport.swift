//
//  TestSupport.swift
//  OpenLaneTests
//
//  Shared fakes and factories for the unit tests.
//

import Foundation
@testable import OpenLane

/// A `Clock` that executes `sleep` calls instantly — no real time elapses.
/// Use in tests instead of `ContinuousClock` to keep the suite fast.
struct ImmediateClock: Clock {
    typealias Duration = Swift.Duration
    typealias Instant = ContinuousClock.Instant

    var now: Instant { ContinuousClock().now }
    var minimumResolution: Duration { .zero }
    func sleep(until deadline: Instant, tolerance: Duration?) async throws {}
}

/// Controls what the fake service returns from `fetchVehicles()`.
enum FetchOutcome: Sendable {
    case success([Vehicle])
    case failure(VehicleServiceError)
    case cancelled
}

/// Test double for `VehicleServiceProtocol`. An actor so it satisfies the
/// `Sendable` protocol cleanly and can safely track call counts.
actor FakeVehicleService: VehicleServiceProtocol {
    var fetchOutcome: FetchOutcome
    var bidOutcome: Result<Vehicle, VehicleServiceError>
    private(set) var placeBidCalls = 0
    private(set) var buyNowCalls = 0
    private var updateStreamContinuation: AsyncStream<Vehicle>.Continuation?

    init(fetch: FetchOutcome = .success([]),
         bid: Result<Vehicle, VehicleServiceError> = .failure(.vehicleNotFound)) {
        self.fetchOutcome = fetch
        self.bidOutcome = bid
    }

    nonisolated var vehicleUpdates: AsyncStream<Vehicle> {
        AsyncStream { continuation in
            Task {
                await setContinuation(continuation)
            }
        }
    }

    private func setContinuation(_ continuation: AsyncStream<Vehicle>.Continuation) {
        self.updateStreamContinuation = continuation
    }

    private func broadcastUpdate(_ vehicle: Vehicle) {
        updateStreamContinuation?.yield(vehicle)
    }

    func fetchVehicles() async throws -> [Vehicle] {
        switch fetchOutcome {
        case .success(let vehicles): return vehicles
        case .failure(let error): throw error
        case .cancelled: throw CancellationError()
        }
    }

    func placeBid(vehicleId: UUID, amount: Int) async throws -> Vehicle {
        placeBidCalls += 1
        let updated = try bidOutcome.get()
        broadcastUpdate(updated)
        return updated
    }

    func buyNow(vehicleId: UUID) async throws -> Vehicle {
        buyNowCalls += 1
        let updated = try bidOutcome.get()
        broadcastUpdate(updated)
        return updated
    }
}

/// Auction-start values that map deterministically to a status after the
/// model's "normalize relative to now" transform.
enum TestDates {
    static let testAnchor = Date(timeIntervalSince1970: 1_800_000_000)
    /// Far in the past relative to anchor.
    static let closed = testAnchor.addingTimeInterval(-400 * 86_400)
    /// Far in the future relative to anchor.
    static let upcoming = testAnchor.addingTimeInterval(400 * 86_400)
}

extension Vehicle {
    /// Builds a Vehicle with sensible defaults; tests override only what they assert on.
    static func make(
        id: UUID = UUID(),
        make: String = "Mazda",
        model: String = "CX-5",
        odometerKm: Int = 20_000,
        conditionGrade: Double = 4.0,
        damageNotes: [String] = [],
        auctionStart: Date = Date(),
        startingBid: Int = 10_000,
        reservePrice: Int? = nil,
        buyNowPrice: Int? = nil,
        currentBid: Int? = nil,
        bidCount: Int = 0
    ) -> Vehicle {
        Vehicle(
            id: id,
            vin: "VINTEST\(UInt(bitPattern: id.hashValue) % 100_000)",
            year: 2024,
            make: make,
            model: model,
            trim: "Base",
            bodyStyle: "SUV",
            exteriorColor: "Blue",
            interiorColor: "Black",
            engine: "2.5L I4",
            transmission: "automatic",
            drivetrain: "AWD",
            odometerKm: odometerKm,
            fuelType: "gasoline",
            conditionGrade: conditionGrade,
            conditionReport: "Clean",
            damageNotes: damageNotes,
            titleStatus: "clean",
            province: "Ontario",
            city: "Toronto",
            auctionStart: auctionStart,
            startingBid: startingBid,
            reservePrice: reservePrice,
            buyNowPrice: buyNowPrice,
            images: [],
            sellingDealership: "Test Dealer",
            lot: "A-1",
            currentBid: currentBid,
            bidCount: bidCount
        )
    }
}
