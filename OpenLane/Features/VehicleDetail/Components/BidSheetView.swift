//
//  BidSheetView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct BidSheetView: View {
    @Bindable var viewModel: VehicleDetailViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()

                if viewModel.showSuccessMessage {
                    BidSuccessOverlay(vehicle: viewModel.vehicle)
                } else {
                    BidEntryForm(
                        viewModel: viewModel,
                        onSubmitBid: { await submitBid() },
                        onBuyNow: { await performBuyNow() }
                    )
                }
            }
            .navigationTitle("Place Bid")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !viewModel.showSuccessMessage {
                        Button("Cancel") { dismiss() }
                            .disabled(viewModel.isPlacingBid)
                    }
                }
            }
        }
        .presentationDetents([.fraction(0.55), .large])
        .presentationDragIndicator(.visible)
    }

    private func submitBid() async {
        if await viewModel.placeBid() { await handleSuccess() }
    }

    private func performBuyNow() async {
        if await viewModel.buyNow() { await handleSuccess() }
    }

    private func handleSuccess() async {
        triggerNotificationHaptic(type: .success)
        try? await Task.sleep(for: .seconds(1.8))
        dismiss()
    }

    private func triggerNotificationHaptic(type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}

// MARK: - Bid Entry Form

private struct BidEntryForm: View {
    @Bindable var viewModel: VehicleDetailViewModel
    let onSubmitBid: () async -> Void
    let onBuyNow: () async -> Void

    private var canBid: Bool {
        viewModel.vehicle.auctionStatus == .live
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Current Price")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        Text(viewModel.vehicle.formattedPrice(viewModel.vehicle.effectivePrice))
                            .font(.title)
                            .fontWeight(.bold)
                    }
                    Spacer()
                    if canBid {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Minimum Bid Required")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            Text(viewModel.vehicle.formattedPrice(viewModel.minimumBid))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 10)

                if viewModel.vehicle.reserveState != nil {
                    HStack {
                        ReserveStatusLabel(vehicle: viewModel.vehicle)
                        Spacer()
                    }
                    .padding(.horizontal)
                }

                if canBid {
                    HStack {
                        Text("$")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(.secondary)

                        TextField("Enter Bid", text: $viewModel.bidAmountText)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.leading)
                    }
                    .padding()
                    .background(Color(uiColor: .secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)

                    HStack(spacing: 12) {
                        BidIncrementButton(amount: 100) { viewModel.incrementBid(by: 100) }
                        BidIncrementButton(amount: 500) { viewModel.incrementBid(by: 500) }
                        BidIncrementButton(amount: 1000) { viewModel.incrementBid(by: 1000) }
                    }
                    .padding(.horizontal)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .foregroundStyle(.blue)
                        Text("Bidding opens ")
                            .foregroundStyle(.secondary)
                        + Text(viewModel.vehicle.auctionStartDate, style: .relative)
                            .foregroundStyle(.primary)
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .padding(.horizontal)
                }

                if let errorMsg = viewModel.bidErrorMessage {
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .bold()
                        .padding(.horizontal)
                        .multilineTextAlignment(.center)
                }

                if canBid {
                    Button {
                        triggerHaptic(style: .medium)
                        Task { await onSubmitBid() }
                    } label: {
                        HStack {
                            if viewModel.isPlacingBid {
                                ProgressView()
                                    .tint(.white)
                                    .padding(.trailing, 8)
                            }
                            Text(viewModel.isPlacingBid ? "Placing Bid..." : "Submit Bid")
                                .fontWeight(.bold)
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(viewModel.isPlacingBid)
                    .padding(.horizontal)
                }

                if viewModel.vehicle.isBuyNowAvailable, let buyNowPrice = viewModel.vehicle.buyNowPrice {
                    Button {
                        triggerHaptic(style: .medium)
                        Task { await onBuyNow() }
                    } label: {
                        Text("Buy Now for \(viewModel.vehicle.formattedPrice(buyNowPrice))")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.green)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.green.opacity(0.4), lineWidth: 1)
                            )
                    }
                    .disabled(viewModel.isPlacingBid)
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 20)
        }
    }

    private func triggerHaptic(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
}

// MARK: - Bid Increment Button

private struct BidIncrementButton: View {
    let amount: Int
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text("+\(amount.formatted(.currency(code: "USD").precision(.fractionLength(0))))")
                .font(.subheadline)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.blue.opacity(0.1))
                .foregroundStyle(.blue)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Success Overlay

private struct BidSuccessOverlay: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 70))
                .foregroundStyle(.green)
                .transition(.scale)

            Text("Bid Placed Successfully!")
                .font(.title2)
                .fontWeight(.bold)

            Text("You are currently the highest bidder.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(vehicle.formattedPrice(vehicle.currentBid ?? 0))
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.green)
        }
        .padding()
    }
}
