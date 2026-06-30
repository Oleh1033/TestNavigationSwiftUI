//
//  VehicleDetailView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct VehicleDetailView: View {
    @State private var viewModel: VehicleDetailViewModel
    @State private var showBidSheet = false

    init(viewModel: VehicleDetailViewModel) {
        self._viewModel = State(wrappedValue: viewModel)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let date = Date()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VehicleImageCarousel(images: viewModel.vehicle.images)
                            .frame(height: 250)

                        VStack(alignment: .leading, spacing: 20) {
                            VehicleDetailTitleHeader(vehicle: viewModel.vehicle, date: date)

                            Divider()

                            VehicleAuctionTimerBanner(vehicle: viewModel.vehicle, date: date)

                            VehicleBuyNowBanner(vehicle: viewModel.vehicle, date: date)

                            VehicleSpecificationsSection(vehicle: viewModel.vehicle)
                            VehicleConditionCard(vehicle: viewModel.vehicle)
                            VehicleDamageNotesSection(vehicle: viewModel.vehicle)
                            VehicleDealershipSection(vehicle: viewModel.vehicle)
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 32)
                }

                VehicleDetailBottomBar(
                    vehicle: viewModel.vehicle,
                    date: date,
                    participation: viewModel.participation,
                    showBidSheet: $showBidSheet
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                FavoriteButton(isFavorite: viewModel.isFavorite) {
                    viewModel.toggleFavorite()
                }
            }
        }
        .sheet(isPresented: $showBidSheet) {
            BidSheetView(viewModel: viewModel)
        }
    }
}

// MARK: - Title Header

private struct VehicleDetailTitleHeader: View {
    let vehicle: Vehicle
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(vehicle.displayTitle)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)

                Spacer()

                StatusBadge(status: vehicle.auctionStatus(at: date))
            }

            Text(vehicle.displaySubtitle)
                .font(.headline)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Label(vehicle.formattedOdometer, systemImage: "speedometer")
                Label(vehicle.displayLocation, systemImage: "mappin.and.ellipse")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
    }
}

// MARK: - Auction Timer Banner

private struct VehicleAuctionTimerBanner: View {
    let vehicle: Vehicle
    let date: Date

    var body: some View {
        let status = vehicle.auctionStatus(at: date)
        HStack {
            switch status {
            case .live:
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .foregroundStyle(.red)
                    Text("Bidding Ends in:")
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(vehicle.auctionEndDate, style: .timer)
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                        .monospacedDigit()
                }
            case .upcoming:
                HStack(spacing: 8) {
                    Image(systemName: "calendar")
                        .foregroundStyle(.blue)
                    Text("Auction starts in:")
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(vehicle.auctionStartDate, style: .relative)
                        .fontWeight(.bold)
                        .foregroundStyle(.blue)
                }
            case .closed:
                HStack(spacing: 8) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                    Text("Auction has ended.")
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding()
        .background(bannerColor(for: status).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func bannerColor(for status: AuctionStatus) -> Color {
        switch status {
        case .live:     return .red
        case .upcoming: return .blue
        case .closed:   return .secondary
        }
    }
}

// MARK: - Buy Now Banner

private struct VehicleBuyNowBanner: View {
    let vehicle: Vehicle
    let date: Date

    var body: some View {
        if vehicle.isBuyNowAvailable(at: date), let buyNow = vehicle.buyNowPrice {
            HStack(spacing: 10) {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Buy Now Available")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    Text("Skip the bidding and purchase outright.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(vehicle.formattedPrice(buyNow))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.green)
            }
            .padding()
            .background(Color.green.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Dealership Section

private struct VehicleDealershipSection: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Seller Details")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(vehicle.sellingDealership, systemImage: "building.2.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Text("Lot \(vehicle.lot)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color(uiColor: .systemGray5))
                        .clipShape(Capsule())
                }

                Label(vehicle.displayLocation, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

// MARK: - Bottom Action Bar

private struct VehicleDetailBottomBar: View {
    let vehicle: Vehicle
    let date: Date
    let participation: BidParticipation?
    @Binding var showBidSheet: Bool

    var body: some View {
        let status = vehicle.auctionStatus(at: date)
        let isBuyNowAvailable = vehicle.isBuyNowAvailable(at: date)
        VStack(spacing: 0) {
            Divider()

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(bidLabel(for: status))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    let currentAmount = vehicle.currentBid ?? vehicle.startingBid
                    Text(currentAmount.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(status == .closed ? Color.secondary : Color.primary)

                    Text(vehicle.bidCount == 0 ? "No bids yet" : "\(vehicle.bidCount) bids placed")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let participation {
                        BidActivityBadge(participation: participation)
                    }

                    ReserveStatusLabel(vehicle: vehicle, date: date)
                }

                Spacer()

                Button { showBidSheet = true } label: {
                    Text(bidButtonTitle(for: status, isBuyNowAvailable: isBuyNowAvailable))
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(bidButtonColor(for: status, isBuyNowAvailable: isBuyNowAvailable))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(status != .live && !isBuyNowAvailable)
                .frame(width: 180)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .background(Color(uiColor: .systemBackground))
        }
    }

    private func bidLabel(for status: AuctionStatus) -> String {
        if status == .closed { return String(localized: "Final Bid") }
        return vehicle.currentBid != nil ? String(localized: "Current Bid") : String(localized: "Starting Bid")
    }

    private func bidButtonTitle(for status: AuctionStatus, isBuyNowAvailable: Bool) -> String {
        switch status {
        case .live:     return String(localized: "Place Bid")
        case .upcoming: return isBuyNowAvailable ? String(localized: "Buy Now") : String(localized: "Starts Soon")
        case .closed:   return String(localized: "Auction Closed")
        }
    }

    private func bidButtonColor(for status: AuctionStatus, isBuyNowAvailable: Bool) -> Color {
        switch status {
        case .live:     return .blue
        case .upcoming: return isBuyNowAvailable ? .green : .blue.opacity(0.4)
        case .closed:   return .secondary.opacity(0.4)
        }
    }
}
