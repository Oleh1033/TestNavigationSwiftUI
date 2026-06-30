//
//  Vehicle+Display.swift
//  OpenLane
//
//  Created by Oleh on 2026-06-29.
//

import Foundation

extension Vehicle {
    var displayTitle: String {
        "\(year) \(make) \(model)"
    }

    var displaySubtitle: String {
        "\(trim) • \(bodyStyle.capitalized)"
    }

    var displayLocation: String {
        "\(city), \(province)"
    }

    var formattedGrade: String {
        String(format: "%.1f", conditionGrade)
    }

    var formattedOdometer: String {
        let formatted = Self.odometerFormatter.string(from: NSNumber(value: odometerKm)) ?? "\(odometerKm)"
        return "\(formatted) km"
    }

    func formattedPrice(_ value: Int) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    nonisolated var reserveStatusText: String {
        reserveStatusText(at: Date())
    }

    func reserveStatusText(at date: Date) -> String {
        switch reserveState(at: date) {
        case .met:          return String(localized: "Reserve met")
        case .notMet:       return String(localized: "Reserve not met")
        case .notMetClosed: return currentBid != nil
                                ? String(localized: "Did not meet reserve · pending seller approval")
                                : String(localized: "Did not meet reserve")
        case .none:         return ""
        }
    }

    private static let odometerFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f
    }()
}
