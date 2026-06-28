//
//  FavoriteButton.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

/// Heart toggle for the watchlist. Used both overlaid on inventory cards and in
/// the detail toolbar.
struct FavoriteButton: View {
    let id: UUID
    /// `true` for the card overlay (renders on top of the photo with a material
    /// backing); `false` for a plain toolbar/inline placement.
    var overlay: Bool = false

    @Environment(BidActivityStore.self) private var activity

    var body: some View {
        Button {
            activity.toggleFavorite(id)
        } label: {
            let isFavorite = activity.isFavorite(id)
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
        .accessibilityLabel(activity.isFavorite(id) ? "Remove from saved" : "Save vehicle")
    }
}
