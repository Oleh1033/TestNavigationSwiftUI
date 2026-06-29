//
//  StatusBadge.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct StatusBadge: View {
    let status: AuctionStatus
    @State private var isPulsing = false

    var body: some View {
        HStack(spacing: 4) {
            if status == .live {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                    .scaleEffect(isPulsing ? 1.4 : 1.0)
                    .opacity(isPulsing ? 0.3 : 1.0)
                    .onAppear {
                        withAnimation(
                            .easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true)
                        ) {
                            isPulsing = true
                        }
                    }
            }

            Text(status.displayName.uppercased())
                .font(.caption2)
                .fontWeight(.bold)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(backgroundColor.opacity(0.15))
        .foregroundStyle(backgroundColor)
        .clipShape(Capsule())
    }

    private var backgroundColor: Color {
        switch status {
        case .live:
            return .green
        case .upcoming:
            return .blue
        case .closed:
            return .secondary
        }
    }
}

#Preview {
    VStack(spacing: 10) {
        StatusBadge(status: .live)
        StatusBadge(status: .upcoming)
        StatusBadge(status: .closed)
    }
}
