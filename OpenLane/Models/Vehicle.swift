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

/// Shared auction business rules so the ViewModel and the service validate
/// against the exact same numbers (no client/server drift).
public enum AuctionRules {
    /// Minimum amount a new bid must exceed the current price by.
    public static let minimumBidIncrement = 100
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
    public let auctionStart: Date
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
        case auctionStart = "auction_start"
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

    /// The price a buyer currently has to beat.
    public var effectivePrice: Int {
        currentBid ?? startingBid
    }

    public func formattedPrice(_ value: Int) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    // MARK: - Reserve / Buy Now

    public var hasReserve: Bool { reservePrice != nil }

    /// Buyer-facing reserve status. We deliberately never expose the reserve
    /// *amount* (that stays secret) — only the binary met / not-met signal, the
    /// way real auctions do.
    public enum ReserveState {
        case met            // current bid has reached the seller's hidden floor
        case notMet         // active auction, floor not yet reached
        case notMetClosed   // auction ended below the floor
    }

    /// `nil` means: don't surface anything. We hide "not met" on auctions that
    /// haven't received a bid yet, to avoid discouraging noise before bidding
    /// has even started.
    public var reserveState: ReserveState? {
        guard let reservePrice else { return nil }

        if (currentBid ?? 0) >= reservePrice {
            return .met
        }
        if auctionStatus == .closed {
            return .notMetClosed
        }
        return bidCount > 0 ? .notMet : nil
    }

    public var reserveStatusText: String {
        switch reserveState {
        case .met:
            return "Reserve met"
        case .notMet:
            return "Reserve not met"
        case .notMetClosed:
            // If there was a high bid, the lot goes to the seller for approval;
            // otherwise it simply didn't sell.
            return currentBid != nil ? "Did not meet reserve · pending seller approval"
                                     : "Did not meet reserve"
        case .none:
            return ""
        }
    }

    public var hasBuyNow: Bool { buyNowPrice != nil }

    /// Buy Now is offered before and during the auction (pre-sale and live), as
    /// long as the auction hasn't closed and the price hasn't already climbed
    /// past the Buy Now price.
    public var isBuyNowAvailable: Bool {
        guard let buyNowPrice else { return false }
        return auctionStatus != .closed && buyNowPrice > effectivePrice
    }

    // MARK: - Auction Scheduling (normalized to "now")
    // The dataset's `auction_start` values are synthetic scheduling data that
    // cluster in early April 2026. We deterministically normalize them around
    // the app's launch time so the prototype always shows a realistic — and
    // *stable* — mix of live / upcoming / closed auctions with working
    // countdowns, instead of deriving state from a random per-launch hash.

    private enum Schedule {
        /// Captured once per launch so normalized dates stay constant during the
        /// session — countdown timers must not reset on every SwiftUI re-render.
        static let launchDate = Date()

        /// Reference point within the dataset window that maps onto "now". Chosen
        /// (~55% through the window) together with `timeScale` to yield a
        /// realistic mix of live / upcoming / closed auctions.
        static let datasetAnchor: Date = {
            var components = DateComponents()
            components.year = 2026
            components.month = 4
            components.day = 3
            components.hour = 22
            components.timeZone = TimeZone(identifier: "UTC")
            return Calendar(identifier: .gregorian).date(from: components) ?? Date()
        }()

        /// Compresses the ~6.5-day dataset spread around "now" so a healthy
        /// share of auctions are live at any moment (≈63 live / 88 upcoming /
        /// 49 closed for the bundled 200-vehicle dataset).
        static let timeScale = 0.5
    }

    /// Deterministic auction length (12–36h) derived from the VIN so it never
    /// changes between launches.
    private var auctionDurationHours: Int {
        let stable = vin.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return 12 + (stable % 25)
    }

    public var auctionStartDate: Date {
        let scaledOffset = auctionStart.timeIntervalSince(Schedule.datasetAnchor) * Schedule.timeScale
        return Schedule.launchDate.addingTimeInterval(scaledOffset)
    }

    public var auctionEndDate: Date {
        auctionStartDate.addingTimeInterval(TimeInterval(auctionDurationHours * 3600))
    }

    public var auctionStatus: AuctionStatus {
        let now = Date()
        if now < auctionStartDate {
            return .upcoming
        } else if now < auctionEndDate {
            return .live
        } else {
            return .closed
        }
    }
}
