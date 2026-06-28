//
//  MockVehicleService.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation

public enum VehicleServiceError: LocalizedError {
    case jsonFileNotFound
    case vehicleNotFound
    case auctionNotActive
    case bidTooLow(minimum: Int)
    case buyNowUnavailable

    public var errorDescription: String? {
        switch self {
        case .jsonFileNotFound:
            return "The vehicle inventory database (vehicles.json) could not be found in the application bundle."
        case .vehicleNotFound:
            return "The requested vehicle could not be found."
        case .auctionNotActive:
            return "Bidding is closed. Bids can only be placed on active (Live Now) auctions."
        case .bidTooLow(let minimum):
            return "Bid too low! You must place a bid of at least $\(minimum.formatted())."
        case .buyNowUnavailable:
            return "Buy Now is no longer available for this vehicle."
        }
    }
}

public actor MockVehicleService: VehicleServiceProtocol {
    public static let shared = MockVehicleService()
    
    private var vehicles: [Vehicle] = []
    private var isInitialized = false
    private var continuations: [UUID: AsyncStream<Vehicle>.Continuation] = [:]

    public nonisolated var vehicleUpdates: AsyncStream<Vehicle> {
        AsyncStream { [weak self] continuation in
            let id = UUID()
            Task { [weak self] in
                await self?.addContinuation(continuation, for: id)
            }
            continuation.onTermination = { [id, weak self] _ in
                Task { [weak self] in
                    await self?.removeContinuation(for: id)
                }
            }
        }
    }

    private func addContinuation(_ continuation: AsyncStream<Vehicle>.Continuation, for id: UUID) {
        continuations[id] = continuation
    }

    private func removeContinuation(for id: UUID) {
        continuations.removeValue(forKey: id)
    }

    private func broadcastUpdate(_ vehicle: Vehicle) {
        for continuation in continuations.values {
            continuation.yield(vehicle)
        }
    }

    /// `auction_start` is a local timestamp without a timezone (e.g. "2026-04-05T19:00:00").
    /// Parse it in UTC so scheduling is deterministic regardless of device locale.
    private static let auctionDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    private init() {}

    public func fetchVehicles() async throws -> [Vehicle] {
        // Simulate network latency (500ms) to demonstrate loading state in modern UI
        try await Task.sleep(for: .nanoseconds(500_000_000))
        
        try loadDataIfNeeded()
        return vehicles
    }

    public func placeBid(vehicleId: UUID, amount: Int) async throws -> Vehicle {
        // Simulate network latency (300ms) for real-time bid processing
        try await Task.sleep(for: .nanoseconds(300_000_000))
        
        try loadDataIfNeeded()

        guard let index = vehicles.firstIndex(where: { $0.id == vehicleId }) else {
            throw VehicleServiceError.vehicleNotFound
        }

        let vehicle = vehicles[index]

        // Validate the vehicle is currently Live
        guard vehicle.auctionStatus == .live else {
            throw VehicleServiceError.auctionNotActive
        }

        // Validate that the new bid clears the current price by the required increment
        let currentHighest = vehicle.effectivePrice
        let minimumRequired = currentHighest + AuctionRules.minimumBidIncrement

        guard amount >= minimumRequired else {
            throw VehicleServiceError.bidTooLow(minimum: minimumRequired)
        }

        // Update in-memory vehicle representation
        var updatedVehicle = vehicle
        updatedVehicle.currentBid = amount
        updatedVehicle.bidCount += 1
        
        vehicles[index] = updatedVehicle
        broadcastUpdate(updatedVehicle)
        return updatedVehicle
    }

    public func buyNow(vehicleId: UUID) async throws -> Vehicle {
        // Simulate network latency for the purchase request
        try await Task.sleep(for: .nanoseconds(300_000_000))

        try loadDataIfNeeded()

        guard let index = vehicles.firstIndex(where: { $0.id == vehicleId }) else {
            throw VehicleServiceError.vehicleNotFound
        }

        let vehicle = vehicles[index]

        // Buy Now is allowed while live or upcoming (pre-sale), but not once the
        // auction has closed or the price has already climbed past it.
        guard vehicle.isBuyNowAvailable, let price = vehicle.buyNowPrice else {
            throw VehicleServiceError.buyNowUnavailable
        }

        var updatedVehicle = vehicle
        updatedVehicle.currentBid = price
        updatedVehicle.bidCount += 1

        vehicles[index] = updatedVehicle
        broadcastUpdate(updatedVehicle)
        return updatedVehicle
    }

    private func loadDataIfNeeded() throws {
        guard !isInitialized else { return }

        // Load the vehicles.json file from the application bundle
        guard let url = Bundle.main.url(forResource: "vehicles", withExtension: "json") else {
            throw VehicleServiceError.jsonFileNotFound
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(Self.auctionDateFormatter)

        let decodedVehicles = try decoder.decode([Vehicle].self, from: data)

        // After normalizing the (synthetic) schedule relative to "now", a lot
        // can land in the `upcoming` window while still carrying bid figures
        // from the dataset. An auction that hasn't opened can't have bids, so we
        // reset those lots to a true pre-auction state. Any later activity
        // (e.g. a pre-sale Buy Now) is a real action and shows normally.
        self.vehicles = decodedVehicles.map { vehicle in
            guard vehicle.auctionStatus == .upcoming else { return vehicle }
            var pristine = vehicle
            pristine.currentBid = nil
            pristine.bidCount = 0
            return pristine
        }
        self.isInitialized = true
    }
}
