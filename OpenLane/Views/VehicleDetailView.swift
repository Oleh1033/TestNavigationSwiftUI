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
        // Detail view shows a single vehicle, so a 1-second tick is cheap.
        // .explicit would fire once at the boundary and risk missing it by milliseconds,
        // leaving the timer counting up with a stale .live status.
        return TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let date = Date()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // MARK: - Image Gallery Carousel
                        VehicleImageCarousel(images: viewModel.vehicle.images)
                            .frame(height: 250)

                        VStack(alignment: .leading, spacing: 20) {
                            // MARK: - Title & Basic Stats
                            titleHeader(at: date)

                            Divider()

                            // MARK: - Auction Timer Banner
                            auctionTimerBanner(at: date)

                            // MARK: - Buy Now Banner
                            buyNowBanner(at: date)

                            // MARK: - Key Specifications
                            VehicleSpecificationsSection(vehicle: viewModel.vehicle)

                            // MARK: - Condition Details
                            VehicleConditionCard(vehicle: viewModel.vehicle)

                            // MARK: - Damage Notes
                            VehicleDamageNotesSection(vehicle: viewModel.vehicle)

                            // MARK: - Dealership Info
                            dealershipSection
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 32)
                }

                // MARK: - Sticky Bottom Action Bar
                bottomActionBar(at: date)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor) // Hides "Back" text in iOS 16+ for cleaner title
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

    // MARK: - Title Header
    private func titleHeader(at date: Date) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(viewModel.vehicle.displayTitle)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)

                Spacer()

                StatusBadge(status: viewModel.vehicle.auctionStatus(at: date))
            }
            
            Text(viewModel.vehicle.displaySubtitle)
                .font(.headline)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 12) {
                Label(viewModel.vehicle.formattedOdometer, systemImage: "speedometer")
                Label(viewModel.vehicle.displayLocation, systemImage: "mappin.and.ellipse")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
        }
    }

    // MARK: - Auction Timer Banner
    private func auctionTimerBanner(at date: Date) -> some View {
        let status = viewModel.vehicle.auctionStatus(at: date)
        return HStack {
            if status == .live {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .foregroundStyle(.red)
                    Text("Bidding Ends in:")
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(viewModel.vehicle.auctionEndDate, style: .timer)
                        .fontWeight(.bold)
                        .foregroundStyle(.red)
                        .monospacedDigit()
                }
            } else if status == .upcoming {
                HStack(spacing: 8) {
                    Image(systemName: "calendar")
                        .foregroundStyle(.blue)
                    Text("Auction starts in:")
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(viewModel.vehicle.auctionStartDate, style: .relative)
                        .fontWeight(.bold)
                        .foregroundStyle(.blue)
                }
            } else {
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
        .background(timerBannerBgColor(for: status).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Buy Now Banner
    @ViewBuilder
    private func buyNowBanner(at date: Date) -> some View {
        if viewModel.vehicle.isBuyNowAvailable(at: date), let buyNow = viewModel.vehicle.buyNowPrice {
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
                Text(viewModel.vehicle.formattedPrice(buyNow))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.green)
            }
            .padding()
            .background(Color.green.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func timerBannerBgColor(for status: AuctionStatus) -> Color {
        switch status {
        case .live: return .red
        case .upcoming: return .blue
        case .closed: return .secondary
        }
    }

    // MARK: - Dealership Section
    private var dealershipSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Seller Details")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(viewModel.vehicle.sellingDealership, systemImage: "building.2.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Text("Lot \(viewModel.vehicle.lot)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color(uiColor: .systemGray5))
                        .clipShape(Capsule())
                }
                
                Label(viewModel.vehicle.displayLocation, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Bottom Action Bar
    private func bottomActionBar(at date: Date) -> some View {
        let status = viewModel.vehicle.auctionStatus(at: date)
        let isBuyNowAvailable = viewModel.vehicle.isBuyNowAvailable(at: date)
        return VStack(spacing: 0) {
            Divider()

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(status == .closed ? "Final Bid" : (viewModel.vehicle.currentBid != nil ? "Current Bid" : "Starting Bid"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    let currentAmount = viewModel.vehicle.currentBid ?? viewModel.vehicle.startingBid
                    Text(currentAmount.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(status == .closed ? Color.secondary : Color.primary)

                    Text(viewModel.vehicle.bidCount == 0 ? "No bids yet" : "\(viewModel.vehicle.bidCount) bids placed")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let participation = viewModel.participation {
                        BidActivityBadge(participation: participation)
                    }

                    ReserveStatusLabel(vehicle: viewModel.vehicle, date: date)
                }

                Spacer()

                // Bid / Buy Now button
                Button(action: { showBidSheet = true }) {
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

    private func bidButtonTitle(for status: AuctionStatus, isBuyNowAvailable: Bool) -> String {
        switch status {
        case .live:     return "Place Bid"
        case .upcoming: return isBuyNowAvailable ? "Buy Now" : "Starts Soon"
        case .closed:   return "Auction Closed"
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
