//
//  MockVehicleService.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation

enum VehicleServiceError: LocalizedError {
    case jsonFileNotFound
    case vehicleNotFound
    case auctionNotActive
    case bidTooLow(minimum: Int)
    case buyNowUnavailable

    var errorDescription: String? {
        switch self {
        case .jsonFileNotFound:
            return String(localized: "The vehicle inventory database (vehicles.json) could not be found in the application bundle.")
        case .vehicleNotFound:
            return String(localized: "The requested vehicle could not be found.")
        case .auctionNotActive:
            return String(localized: "Bidding is closed. Bids can only be placed on active (Live Now) auctions.")
        case .bidTooLow(let minimum):
            return String(localized: "Bid too low! You must place a bid of at least $\(minimum.formatted()).")
        case .buyNowUnavailable:
            return String(localized: "Buy Now is no longer available for this vehicle.")
        }
    }
}

actor MockVehicleService: VehicleServiceProtocol {
    private var vehicles: [Vehicle] = []
    private var isInitialized = false
    private var continuations: [UUID: AsyncStream<Vehicle>.Continuation] = [:]

    nonisolated var vehicleUpdates: AsyncStream<Vehicle> {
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

    private let clock: any Clock<Duration>

    init(clock: any Clock<Duration> = ContinuousClock()) {
        self.clock = clock
    }

    func fetchVehicles() async throws -> [Vehicle] {
        try await clock.sleep(for: .milliseconds(500))
        try await loadDataIfNeeded()
        return vehicles
    }

    func placeBid(vehicleId: UUID, amount: Int) async throws -> Vehicle {
        try await clock.sleep(for: .milliseconds(300))
        try await loadDataIfNeeded()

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

    func buyNow(vehicleId: UUID) async throws -> Vehicle {
        try await clock.sleep(for: .milliseconds(300))
        try await loadDataIfNeeded()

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

    private func loadDataIfNeeded() async throws {
        guard !isInitialized else { return }
        guard let url = Bundle.main.url(forResource: "vehicles", withExtension: "json") else {
            throw VehicleServiceError.jsonFileNotFound
        }
        let data = try await Task.detached(priority: .utility) {
            try Data(contentsOf: url)
        }.value
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(Self.auctionDateFormatter)
        let decodedVehicles = try decoder.decode([Vehicle].self, from: data)
        self.vehicles = decodedVehicles.map { VehicleMapper.map($0) }
        self.isInitialized = true
    }
}
