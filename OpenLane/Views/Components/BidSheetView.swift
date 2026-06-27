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
        .presentationDetents([.fraction(0.45)])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Bid Entry Form
    private var bidEntryForm: some View {
        VStack(spacing: 20) {
            // Price Display
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Price")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text((viewModel.vehicle.currentBid ?? viewModel.vehicle.startingBid).formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.title)
                        .fontWeight(.bold)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Minimum Bid Required")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    let minRequired = (viewModel.vehicle.currentBid ?? viewModel.vehicle.startingBid) + 100
                    Text(minRequired.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
            .padding(.top, 10)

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
                Button(action: {
                    viewModel.incrementBid(by: 100)
                    triggerHaptic(style: .light)
                }) {
                    Text("+$100")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Button(action: {
                    viewModel.incrementBid(by: 500)
                    triggerHaptic(style: .light)
                }) {
                    Text("+$500")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Button(action: {
                    viewModel.incrementBid(by: 1000)
                    triggerHaptic(style: .light)
                }) {
                    Text("+$1,000")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal)

            // Inline error message
            if let errorMsg = viewModel.bidErrorMessage {
                Text(errorMsg)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .bold()
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            }

            // Submit Button
            Button(action: {
                triggerHaptic(style: .medium)
                Task {
                    await viewModel.placeBid(onSuccess: { updatedVehicle in
                        triggerNotificationHaptic(type: .success)
                        onBidSuccess(updatedVehicle)
                        // Wait a short moment to show the success state, then dismiss
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            dismiss()
                        }
                    })
                }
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
            .padding(.bottom, 20)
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
            
            Text((viewModel.vehicle.currentBid ?? 0).formatted(.currency(code: "USD").precision(.fractionLength(0))))
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.green)
        }
        .padding()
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
