//
//  Vehicle.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation

public enum AuctionStatus: String, Codable, CaseIterable {
    case live = "Live Now"
    case upcoming = "Upcoming"
    case closed = "Closed"
}

public struct Vehicle: Codable, Identifiable, Hashable {
    public let id: UUID
    public let vin: String
    public let year: Int
    public let make: String
    public let model: String
    public let trim: String
    public let bodyStyle: String
    public let exteriorColor: String
    public let interiorColor: String
    public let engine: String
    public let transmission: String
    public let drivetrain: String
    public let odometerKm: Int
    public let fuelType: String
    public let conditionGrade: Double
    public let conditionReport: String
    public let damageNotes: [String]
    public let titleStatus: String
    public let province: String
    public let city: String
    public let startingBid: Int
    public let reservePrice: Int?
    public let buyNowPrice: Int?
    public let images: [String]
    public let sellingDealership: String
    public let lot: String
    public var currentBid: Int?
    public var bidCount: Int

    public enum CodingKeys: String, CodingKey {
        case id
        case vin
        case year
        case make
        case model
        case trim
        case bodyStyle = "body_style"
        case exteriorColor = "exterior_color"
        case interiorColor = "interior_color"
        case engine
        case transmission
        case drivetrain
        case odometerKm = "odometer_km"
        case fuelType = "fuel_type"
        case conditionGrade = "condition_grade"
        case conditionReport = "condition_report"
        case damageNotes = "damage_notes"
        case titleStatus = "title_status"
        case province
        case city
        case startingBid = "starting_bid"
        case reservePrice = "reserve_price"
        case buyNowPrice = "buy_now_price"
        case images
        case sellingDealership = "selling_dealership"
        case lot
        case currentBid = "current_bid"
        case bidCount = "bid_count"
    }

    // MARK: - UI Helpers

    public var displayTitle: String {
        "\(year) \(make) \(model)"
    }

    public var displaySubtitle: String {
        "\(trim) • \(bodyStyle.capitalized)"
    }

    public var formattedOdometer: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let formattedNumber = formatter.string(from: NSNumber(value: odometerKm)) ?? "\(odometerKm)"
        return "\(formattedNumber) km"
    }

    public var formattedGrade: String {
        String(format: "%.1f", conditionGrade)
    }

    public var displayLocation: String {
        "\(city), \(province)"
    }

    // MARK: - Dynamic Mock Auction Properties
    // Based on the ID hash to make a robust, realistic scheduling simulation.

    public var auctionStatus: AuctionStatus {
        let hash = abs(id.hashValue)
        let stateMod = hash % 10
        if stateMod < 4 {
            return .live
        } else if stateMod < 7 {
            return .upcoming
        } else {
            return .closed
        }
    }

    public var auctionEndDate: Date {
        let hash = abs(id.hashValue)
        let hoursOffset = (hash % 12) + 1 // 1 to 12 hours from now
        
        switch auctionStatus {
        case .live:
            // Ends hours in the future
            return Date().addingTimeInterval(TimeInterval(hoursOffset * 3600))
        case .upcoming:
            // Starts in future, ends 24 hours later
            return Date().addingTimeInterval(TimeInterval((hoursOffset + 24) * 3600))
        case .closed:
            // Ended in the past
            return Date().addingTimeInterval(TimeInterval(-hoursOffset * 3600))
        }
    }

    public var auctionStartDate: Date {
        switch auctionStatus {
        case .live:
            // Started hours in the past
            let hash = abs(id.hashValue)
            let hoursOffset = (hash % 6) + 1
            return Date().addingTimeInterval(TimeInterval(-hoursOffset * 3600))
        case .upcoming:
            // Starts in future
            let hash = abs(id.hashValue)
            let hoursOffset = (hash % 12) + 1
            return Date().addingTimeInterval(TimeInterval(hoursOffset * 3600))
        case .closed:
            // Ended, started 24 hours before ending
            return auctionEndDate.addingTimeInterval(-24 * 3600)
        }
    }
}
