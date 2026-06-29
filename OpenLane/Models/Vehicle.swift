//
//  Vehicle.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import Foundation

enum AuctionStatus: String, CaseIterable {
    case live     = "live"
    case upcoming = "upcoming"
    case closed   = "closed"

    var displayName: String {
        switch self {
        case .live:     return "Live Now"
        case .upcoming: return "Upcoming"
        case .closed:   return "Closed"
        }
    }
}

/// Shared auction business rules so the ViewModel and the service validate
/// against the exact same numbers (no client/server drift).
enum AuctionRules {
    /// Minimum amount a new bid must exceed the current price by.
    static let minimumBidIncrement = 100
}

struct Vehicle: Decodable, Identifiable, Hashable, Sendable {
    let id: UUID
    let vin: String
    let year: Int
    let make: String
    let model: String
    let trim: String
    let bodyStyle: String
    let exteriorColor: String
    let interiorColor: String
    let engine: String
    let transmission: String
    let drivetrain: String
    let odometerKm: Int
    let fuelType: String
    let conditionGrade: Double
    let conditionReport: String
    let damageNotes: [String]
    let titleStatus: String
    let province: String
    let city: String
    let auctionStart: Date
    let startingBid: Int
    let reservePrice: Int?
    let buyNowPrice: Int?
    var images: [String]
    let sellingDealership: String
    let lot: String
    var currentBid: Int?
    var bidCount: Int

    var auctionStartDate: Date
    var auctionEndDate: Date

    enum CodingKeys: String, CodingKey {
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

    init(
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
        self.images = images
        self.sellingDealership = sellingDealership
        self.lot = lot
        self.currentBid = currentBid
        self.bidCount = bidCount

        self.auctionStartDate = auctionStartDate ?? auctionStart
        if let auctionEndDate {
            self.auctionEndDate = auctionEndDate
        } else {
            let stable = vin.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
            let durationHours = 12 + (stable % 25)
            self.auctionEndDate = self.auctionStartDate.addingTimeInterval(TimeInterval(durationHours * 3600))
        }
    }

    init(from decoder: any Decoder) throws {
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
        self.images = try container.decode([String].self, forKey: .images)
        self.sellingDealership = try container.decode(String.self, forKey: .sellingDealership)
        self.lot = try container.decode(String.self, forKey: .lot)
        self.currentBid = try container.decodeIfPresent(Int.self, forKey: .currentBid)
        self.bidCount = try container.decode(Int.self, forKey: .bidCount)

        // Raw dates — VehicleMapper.map sets the Schedule-normalized values
        self.auctionStartDate = decAuctionStart
        self.auctionEndDate = decAuctionStart
    }

    // MARK: - UI Helpers

    var displayTitle: String {
        "\(year) \(make) \(model)"
    }

    var displaySubtitle: String {
        "\(trim) • \(bodyStyle.capitalized)"
    }

    var formattedOdometer: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let formattedNumber = formatter.string(from: NSNumber(value: odometerKm)) ?? "\(odometerKm)"
        return "\(formattedNumber) km"
    }

    var formattedGrade: String {
        String(format: "%.1f", conditionGrade)
    }

    var displayLocation: String {
        "\(city), \(province)"
    }

    /// The price a buyer currently has to beat.
    var effectivePrice: Int {
        currentBid ?? startingBid
    }

    func formattedPrice(_ value: Int) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    // MARK: - Reserve / Buy Now

    var hasReserve: Bool { reservePrice != nil }

    /// Buyer-facing reserve status. We deliberately never expose the reserve
    /// *amount* (that stays secret) — only the binary met / not-met signal, the
    /// way real auctions do.
    enum ReserveState {
        case met            // current bid has reached the seller's hidden floor
        case notMet         // active auction, floor not yet reached
        case notMetClosed   // auction ended below the floor
    }

    /// `nil` means: don't surface anything. We hide "not met" on auctions that
    /// haven't received a bid yet, to avoid discouraging noise before bidding
    /// has even started.
    nonisolated var reserveState: ReserveState? {
        reserveState(at: Date())
    }

    func reserveState(at date: Date) -> ReserveState? {
        guard let reservePrice else { return nil }

        if (currentBid ?? 0) >= reservePrice {
            return .met
        }
        if auctionStatus(at: date) == .closed {
            return .notMetClosed
        }
        return bidCount > 0 ? .notMet : nil
    }

    nonisolated var reserveStatusText: String {
        reserveStatusText(at: Date())
    }

    func reserveStatusText(at date: Date) -> String {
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

    var hasBuyNow: Bool { buyNowPrice != nil }

    /// Buy Now is offered before and during the auction (pre-sale and live), as
    /// long as the auction hasn't closed and the price hasn't already climbed
    /// past the Buy Now price.
    nonisolated var isBuyNowAvailable: Bool {
        isBuyNowAvailable(at: Date())
    }

    func isBuyNowAvailable(at date: Date) -> Bool {
        guard let buyNowPrice else { return false }
        return auctionStatus(at: date) != .closed && buyNowPrice > effectivePrice
    }

    nonisolated var auctionStatus: AuctionStatus {
        auctionStatus(at: Date())
    }

    func auctionStatus(at date: Date) -> AuctionStatus {
        if date < auctionStartDate {
            return .upcoming
        } else if date < auctionEndDate {
            return .live
        } else {
            return .closed
        }
    }
}
