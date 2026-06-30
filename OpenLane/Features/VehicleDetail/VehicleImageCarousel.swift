//
//  VehicleImageCarousel.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-29.
//

import SwiftUI

struct VehicleImageCarousel: View {
    let images: [String]

    var body: some View {
        TabView {
            if images.isEmpty {
                placeholder
            } else {
                ForEach(Array(images.enumerated()), id: \.offset) { _, imageUrl in
                    CachedAsyncImage(url: URL(string: imageUrl)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 250)
                            .clipped()
                    } placeholder: {
                        placeholder
                    }
                    .id(imageUrl)
                }
            }
        }
        .tabViewStyle(.page)
        .background(Color(uiColor: .systemGray6))
    }

    private var placeholder: some View {
        ZStack {
            Color(uiColor: .systemGray5)
            VStack(spacing: 8) {
                Image(systemName: "car.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.secondary)
                Text("No Photo Available")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    VehicleImageCarousel(images: [
        "https://placehold.co/800x600/1a1a2e/eaeaea?text=Photo+1.png",
        "https://placehold.co/800x600/2e1a1a/eaeaea?text=Photo+2.png"
    ])
    .frame(height: 250)
}
