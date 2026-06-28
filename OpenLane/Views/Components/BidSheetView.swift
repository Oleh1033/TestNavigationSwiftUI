//
//  BidSheetView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct BidSheetView: View {
    @Bindable var viewModel: VehicleDetailViewModel
    let onBidSuccess: (Vehicle) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(BidActivityStore.self) private var activity

    var body: some View {
        NavigationStack {
            ZStack {
                // Background color
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()

                if viewModel.showSuccessMessage {
                    successOverlay
                } else {
                    bidEntryForm
                }
            }
            .navigationTitle("Place Bid")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !viewModel.showSuccessMessage {
                        Button("Cancel") {
                            dismiss()
                        }
                        .disabled(viewModel.isPlacingBid)
                    }
                }
            }
        }
        .presentationDetents([.fraction(0.55), .large])
        .presentationDragIndicator(.visible)
    }

    /// Bidding is only possible on a live auction; upcoming auctions only offer Buy Now.
    private var canBid: Bool {
        viewModel.vehicle.auctionStatus == .live
    }

    // MARK: - Bid Entry Form
    private var bidEntryForm: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Price Display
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

                // Reserve status
                reserveStatusRow

                if canBid {
                    // Custom Bid Field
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

                    // Preset Bid Increments
                    HStack(spacing: 12) {
                        incrementButton(amount: 100)
                        incrementButton(amount: 500)
                        incrementButton(amount: 1000)
                    }
                    .padding(.horizontal)
                } else {
                    // Upcoming auction: bidding not open yet, only Buy Now.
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

                // Inline error message
                if let errorMsg = viewModel.bidErrorMessage {
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .bold()
                        .padding(.horizontal)
                        .multilineTextAlignment(.center)
                }

                // Submit Button (live auctions only)
                if canBid {
                    Button(action: {
                        triggerHaptic(style: .medium)
                        Task { await submitBid() }
                    }) {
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

                // Buy Now option
                if viewModel.vehicle.isBuyNowAvailable, let buyNowPrice = viewModel.vehicle.buyNowPrice {
                    Button(action: {
                        triggerHaptic(style: .medium)
                        Task { await performBuyNow() }
                    }) {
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

    @ViewBuilder
    private var reserveStatusRow: some View {
        if viewModel.vehicle.reserveState != nil {
            HStack {
                ReserveStatusLabel(vehicle: viewModel.vehicle)
                Spacer()
            }
            .padding(.horizontal)
        }
    }

    private func incrementButton(amount: Int) -> some View {
        Button(action: {
            viewModel.incrementBid(by: amount)
            triggerHaptic(style: .light)
        }) {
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

    // MARK: - Success Overlay
    private var successOverlay: some View {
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

            Text(viewModel.vehicle.formattedPrice(viewModel.vehicle.currentBid ?? 0))
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.green)
        }
        .padding()
    }

    // MARK: - Bid Submission

    private func submitBid() async {
        let success = await viewModel.placeBid()
        if success {
            activity.recordBid(vehicleId: viewModel.vehicle.id,
                               amount: viewModel.vehicle.currentBid ?? 0)
            await handleSuccess()
        }
    }

    private func performBuyNow() async {
        let success = await viewModel.buyNow()
        if success {
            activity.recordPurchase(vehicleId: viewModel.vehicle.id,
                                    amount: viewModel.vehicle.currentBid ?? 0)
            await handleSuccess()
        }
    }

    private func handleSuccess() async {
        triggerNotificationHaptic(type: .success)
        onBidSuccess(viewModel.vehicle)
        // Briefly show the success state, then dismiss. Cancellation-aware:
        // if the sheet is torn down first, the sleep simply returns.
        try? await Task.sleep(for: .seconds(1.8))
        dismiss()
    }

    // MARK: - Haptics Helper
    private func triggerHaptic(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    private func triggerNotificationHaptic(type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}
