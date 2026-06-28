//
//  VehicleServiceProtocol.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation

public protocol VehicleServiceProtocol: Sendable {
    func fetchVehicles() async throws -> [Vehicle]
    func placeBid(vehicleId: UUID, amount: Int) async throws -> Vehicle
    /// Purchases the vehicle outright at its Buy Now price. Unlike bidding,
    /// this is allowed before the auction goes live (pre-sale purchase).
    func buyNow(vehicleId: UUID) async throws -> Vehicle
    
    /// A reactive stream of vehicle state updates (e.g. bids, purchases).
    var vehicleUpdates: AsyncStream<Vehicle> { get }
}
