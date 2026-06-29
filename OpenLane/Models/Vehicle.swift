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

public struct Vehicle: Codable, Identifiable, Hashable, Sendable {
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

    public let auctionStartDate: Date
    public let auctionEndDate: Date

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

    public init(
        id: UUID,
        vin: String,
        year: Int,
        make: String,
        model: String,
        trim: String,
        bodyStyle: String,
        exteriorColor: String,
        interiorColor: String,
        engine: String,
        transmission: String,
        drivetrain: String,
        odometerKm: Int,
        fuelType: String,
        conditionGrade: Double,
        conditionReport: String,
        damageNotes: [String],
        titleStatus: String,
        province: String,
        city: String,
        auctionStart: Date,
        startingBid: Int,
        reservePrice: Int?,
        buyNowPrice: Int?,
        images: [String],
        sellingDealership: String,
        lot: String,
        currentBid: Int?,
        bidCount: Int,
        auctionStartDate: Date? = nil,
        auctionEndDate: Date? = nil
    ) {
        self.id = id
        self.vin = vin
        self.year = year
        self.make = make
        self.model = model
        self.trim = trim
        self.bodyStyle = bodyStyle
        self.exteriorColor = exteriorColor
        self.interiorColor = interiorColor
        self.engine = engine
        self.transmission = transmission
        self.drivetrain = drivetrain
        self.odometerKm = odometerKm
        self.fuelType = fuelType
        self.conditionGrade = conditionGrade
        self.conditionReport = conditionReport
        self.damageNotes = damageNotes
        self.titleStatus = titleStatus
        self.province = province
        self.city = city
        self.auctionStart = auctionStart
        self.startingBid = startingBid
        self.reservePrice = reservePrice
        self.buyNowPrice = buyNowPrice
        self.images = Self.normalizeImageURLs(images)
        self.sellingDealership = sellingDealership
        self.lot = lot
        self.currentBid = currentBid
        self.bidCount = bidCount

        if let auctionStartDate {
            self.auctionStartDate = auctionStartDate
        } else {
            let scaledOffset = auctionStart.timeIntervalSince(Schedule.datasetAnchor) * Schedule.timeScale
            self.auctionStartDate = Schedule.launchDate.addingTimeInterval(scaledOffset)
        }

        if let auctionEndDate {
            self.auctionEndDate = auctionEndDate
        } else {
            let stable = vin.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
            let durationHours = 12 + (stable % 25)
            self.auctionEndDate = self.auctionStartDate.addingTimeInterval(TimeInterval(durationHours * 3600))
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.vin = try container.decode(String.self, forKey: .vin)
        self.year = try container.decode(Int.self, forKey: .year)
        self.make = try container.decode(String.self, forKey: .make)
        self.model = try container.decode(String.self, forKey: .model)
        self.trim = try container.decode(String.self, forKey: .trim)
        self.bodyStyle = try container.decode(String.self, forKey: .bodyStyle)
        self.exteriorColor = try container.decode(String.self, forKey: .exteriorColor)
        self.interiorColor = try container.decode(String.self, forKey: .interiorColor)
        self.engine = try container.decode(String.self, forKey: .engine)
        self.transmission = try container.decode(String.self, forKey: .transmission)
        self.drivetrain = try container.decode(String.self, forKey: .drivetrain)
        self.odometerKm = try container.decode(Int.self, forKey: .odometerKm)
        self.fuelType = try container.decode(String.self, forKey: .fuelType)
        self.conditionGrade = try container.decode(Double.self, forKey: .conditionGrade)
        self.conditionReport = try container.decode(String.self, forKey: .conditionReport)
        self.damageNotes = try container.decode([String].self, forKey: .damageNotes)
        self.titleStatus = try container.decode(String.self, forKey: .titleStatus)
        self.province = try container.decode(String.self, forKey: .province)
        self.city = try container.decode(String.self, forKey: .city)
        let decAuctionStart = try container.decode(Date.self, forKey: .auctionStart)
        self.auctionStart = decAuctionStart
        self.startingBid = try container.decode(Int.self, forKey: .startingBid)
        self.reservePrice = try container.decodeIfPresent(Int.self, forKey: .reservePrice)
        self.buyNowPrice = try container.decodeIfPresent(Int.self, forKey: .buyNowPrice)
        let decodedImages = try container.decode([String].self, forKey: .images)
        self.images = Self.normalizeImageURLs(decodedImages)
        self.sellingDealership = try container.decode(String.self, forKey: .sellingDealership)
        self.lot = try container.decode(String.self, forKey: .lot)
        self.currentBid = try container.decodeIfPresent(Int.self, forKey: .currentBid)
        self.bidCount = try container.decode(Int.self, forKey: .bidCount)

        // Compute normalized dates once and store them
        let scaledOffset = decAuctionStart.timeIntervalSince(Schedule.datasetAnchor) * Schedule.timeScale
        let start = Schedule.launchDate.addingTimeInterval(scaledOffset)
        self.auctionStartDate = start
        
        let stable = vin.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let durationHours = 12 + (stable % 25)
        self.auctionEndDate = start.addingTimeInterval(TimeInterval(durationHours * 3600))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(vin, forKey: .vin)
        try container.encode(year, forKey: .year)
        try container.encode(make, forKey: .make)
        try container.encode(model, forKey: .model)
        try container.encode(trim, forKey: .trim)
        try container.encode(bodyStyle, forKey: .bodyStyle)
        try container.encode(exteriorColor, forKey: .exteriorColor)
        try container.encode(interiorColor, forKey: .interiorColor)
        try container.encode(engine, forKey: .engine)
        try container.encode(transmission, forKey: .transmission)
        try container.encode(drivetrain, forKey: .drivetrain)
        try container.encode(odometerKm, forKey: .odometerKm)
        try container.encode(fuelType, forKey: .fuelType)
        try container.encode(conditionGrade, forKey: .conditionGrade)
        try container.encode(conditionReport, forKey: .conditionReport)
        try container.encode(damageNotes, forKey: .damageNotes)
        try container.encode(titleStatus, forKey: .titleStatus)
        try container.encode(province, forKey: .province)
        try container.encode(city, forKey: .city)
        try container.encode(auctionStart, forKey: .auctionStart)
        try container.encode(startingBid, forKey: .startingBid)
        try container.encode(reservePrice, forKey: .reservePrice)
        try container.encode(buyNowPrice, forKey: .buyNowPrice)
        try container.encode(images, forKey: .images)
        try container.encode(sellingDealership, forKey: .sellingDealership)
        try container.encode(lot, forKey: .lot)
        try container.encode(currentBid, forKey: .currentBid)
        try container.encode(bidCount, forKey: .bidCount)
    }

    private static func normalizeImageURLs(_ urls: [String]) -> [String] {
        urls.map { urlString in
            guard urlString.contains("placehold.co"),
                  let url = URL(string: urlString) else {
                return urlString
            }
            
            let path = url.path
            let hasExtension = path.hasSuffix(".png") || path.hasSuffix(".jpg") || path.hasSuffix(".jpeg") || path.hasSuffix("/png")
            
            if !hasExtension {
                var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
                components?.path = path + ".png"
                return components?.url?.absoluteString ?? urlString
            }
            return urlString
        }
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
    public nonisolated var reserveState: ReserveState? {
        reserveState(at: Date())
    }

    public func reserveState(at date: Date) -> ReserveState? {
        guard let reservePrice else { return nil }

        if (currentBid ?? 0) >= reservePrice {
            return .met
        }
        if auctionStatus(at: date) == .closed {
            return .notMetClosed
        }
        return bidCount > 0 ? .notMet : nil
    }

    public nonisolated var reserveStatusText: String {
        reserveStatusText(at: Date())
    }

    public func reserveStatusText(at date: Date) -> String {
        switch reserveState(at: date) {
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
    public nonisolated var isBuyNowAvailable: Bool {
        isBuyNowAvailable(at: Date())
    }

    public func isBuyNowAvailable(at date: Date) -> Bool {
        guard let buyNowPrice else { return false }
        return auctionStatus(at: date) != .closed && buyNowPrice > effectivePrice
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

    public nonisolated var auctionStatus: AuctionStatus {
        auctionStatus(at: Date())
    }

    public func auctionStatus(at date: Date) -> AuctionStatus {
        if date < auctionStartDate {
            return .upcoming
        } else if date < auctionEndDate {
            return .live
        } else {
            return .closed
        }
    }
}
