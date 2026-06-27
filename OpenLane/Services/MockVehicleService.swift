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
        }
    }
}

public actor MockVehicleService: VehicleServiceProtocol {
    public static let shared = MockVehicleService()
    
    private var vehicles: [Vehicle] = []
    private var isInitialized = false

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

        // Validate that the new bid is higher than current bid or starting bid
        let currentHighest = vehicle.currentBid ?? vehicle.startingBid
        let minimumRequired = currentHighest + 100 // Let's enforce a minimum $100 increment

        guard amount >= minimumRequired else {
            throw VehicleServiceError.bidTooLow(minimum: minimumRequired)
        }

        // Update in-memory vehicle representation
        var updatedVehicle = vehicle
        updatedVehicle.currentBid = amount
        updatedVehicle.bidCount += 1
        
        vehicles[index] = updatedVehicle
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
        
        let decodedVehicles = try decoder.decode([Vehicle].self, from: data)
        self.vehicles = decodedVehicles
        self.isInitialized = true
    }
}
