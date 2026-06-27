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
}
