//
//  FavoriteButton.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

/// Presentational heart toggle. Holds no state and knows nothing about the
/// activity store — the owning screen's view model supplies `isFavorite` and
/// handles the `action`.
struct FavoriteButton: View {
    let isFavorite: Bool
    /// `true` for the card overlay (renders on top of the photo with a material
    /// backing); `false` for a plain toolbar/inline placement.
    var overlay: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: overlay ? 16 : 18, weight: .semibold))
                .foregroundStyle(isFavorite ? .red : (overlay ? .white : .primary))
                .padding(overlay ? 8 : 0)
                .background {
                    if overlay {
                        Circle().fill(.ultraThinMaterial)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite ? "Remove from saved" : "Save vehicle")
    }
}
