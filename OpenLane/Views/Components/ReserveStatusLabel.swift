//
//  ReserveStatusLabel.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

/// Shows the buyer-facing reserve status (met / not met / did-not-sell).
/// Renders nothing when there is no reserve or nothing useful to say yet.
struct ReserveStatusLabel: View {
    let vehicle: Vehicle
    /// Anchor date for status evaluation — pass `context.date` from a `TimelineView`.
    var date: Date = Date()
    /// Compact styling for dense places like the inventory card.
    var compact: Bool = false

    var body: some View {
        if let state = vehicle.reserveState(at: date) {
            HStack(spacing: compact ? 3 : 6) {
                Image(systemName: state.iconName)
                Text(vehicle.reserveStatusText(at: date))
                    .fontWeight(.semibold)
            }
            .font(compact ? .caption2 : .caption)
            .foregroundStyle(state.tint)
        }
    }
}

private extension Vehicle.ReserveState {
    var iconName: String {
        switch self {
        case .met: return "checkmark.seal.fill"
        case .notMet: return "exclamationmark.circle.fill"
        case .notMetClosed: return "xmark.seal.fill"
        }
    }

    var tint: Color {
        switch self {
        case .met: return .green
        case .notMet: return .orange
        case .notMetClosed: return .secondary
        }
    }
}
