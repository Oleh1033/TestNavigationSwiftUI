//
//  BidActivityBadge.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

/// Shows the user's standing on a lot they've engaged with (high bid / outbid /
/// purchased). Renders as a colored icon + label to match the app's other
/// status labels.
struct BidActivityBadge: View {
    let participation: BidParticipation
    var compact: Bool = false

    var body: some View {
        HStack(spacing: compact ? 3 : 5) {
            Image(systemName: iconName)
            Text(label)
                .fontWeight(.bold)
        }
        .font(compact ? .caption2 : .caption)
        .foregroundStyle(tint)
    }

    private var iconName: String {
        switch participation {
        case .highBid: return "checkmark.circle.fill"
        case .outbid: return "exclamationmark.circle.fill"
        case .purchased: return "bag.fill"
        }
    }

    private var label: String {
        switch participation {
        case .highBid(let amount): return compact ? String(localized: "High Bid") : String(localized: "High bid · \(Self.money(amount))")
        case .outbid(let amount):  return compact ? String(localized: "Outbid")   : String(localized: "Outbid · \(Self.money(amount))")
        case .purchased:           return String(localized: "Purchased")
        }
    }

    private var tint: Color {
        switch participation {
        case .highBid: return .green
        case .outbid: return .red
        case .purchased: return .blue
        }
    }

    private static func money(_ value: Int) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }
}
