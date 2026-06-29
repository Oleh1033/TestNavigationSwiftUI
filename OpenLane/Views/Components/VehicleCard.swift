//
//  VehicleCard.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct VehicleCard: View {
    let vehicle: Vehicle
    /// The user's standing on this lot, supplied by the owning screen's view model.
    var participation: BidParticipation? = nil

    var body: some View {
        // LazyVStack keeps only ~3-5 visible cards alive, so 1-second ticks are cheap.
        // .explicit risks missing the boundary by milliseconds, leaving the timer
        // counting up with a stale .live status — same bug as VehicleDetailView.
        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let date = Date()
            let status = vehicle.auctionStatus(at: date)
            let isBuyNowAvailable = vehicle.isBuyNowAvailable(at: date)

            VStack(alignment: .leading, spacing: 0) {
                // MARK: - Photo Header
                ZStack(alignment: .topLeading) {
                    CachedAsyncImage(url: URL(string: vehicle.images.first ?? "")) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 180)
                            .clipped()
                    } placeholder: {
                        ZStack {
                            LinearGradient(
                                colors: [Color(uiColor: .systemGray5), Color(uiColor: .systemGray6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            VStack(spacing: 8) {
                                Image(systemName: "car.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.secondary)
                                Text(vehicle.displayTitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .bold()
                            }
                        }
                        .frame(height: 180)
                    }

                    // Badges overlay (status + grade on the left; the watchlist
                    // heart is overlaid at the row level so it stays clear of the
                    // navigation tap target).
                    HStack(spacing: 6) {
                        StatusBadge(status: status)
                        HStack(spacing: 2) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                            Text(vehicle.formattedGrade)
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        Spacer()
                    }
                    .padding(10)
                }
                .frame(height: 180)

                // MARK: - Card Body
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vehicle.displayTitle)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(vehicle.displaySubtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    HStack(spacing: 12) {
                        Label(vehicle.formattedOdometer, systemImage: "speedometer")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Label(vehicle.displayLocation, systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Divider()
                        .padding(.vertical, 2)

                    // MARK: - Price / Bid Info & Countdown Row
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(status == .closed ? "Final Bid" : (vehicle.currentBid != nil ? "Current Bid" : "Starting Bid"))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)

                            Text(vehicle.formattedPrice(vehicle.effectivePrice))
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(priceColor(for: status))

                            Text(vehicle.bidCount == 0 ? "No bids yet" : "\(vehicle.bidCount) bids")
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                            if let participation {
                                BidActivityBadge(participation: participation, compact: true)
                                    .lineLimit(1)
                            }

                            ReserveStatusLabel(vehicle: vehicle, compact: true)
                                .lineLimit(1)
                        }

                        Spacer()

                        // Countdown / Buy Now column
                        VStack(alignment: .trailing, spacing: 2) {
                            if isBuyNowAvailable, let buyNow = vehicle.buyNowPrice {
                                Text("Buy now")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Text(vehicle.formattedPrice(buyNow))
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.green)
                                    .padding(.bottom, 4)
                            }

                            Text(timerLabel(for: status))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)

                            if status == .live {
                                HStack(spacing: 3) {
                                    Image(systemName: "timer")
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                    Text(vehicle.auctionEndDate, style: .timer)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.red)
                                        .monospacedDigit()
                                }
                            } else if status == .upcoming {
                                HStack(spacing: 3) {
                                    Image(systemName: "calendar")
                                        .font(.caption)
                                        .foregroundStyle(.blue)
                                    Text(vehicle.auctionStartDate, style: .relative)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.blue)
                                }
                            } else {
                                Text("Ended")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(12)
            }
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
        }
    }

    private func priceColor(for status: AuctionStatus) -> Color {
        switch status {
        case .live:    return .primary
        case .upcoming: return .blue
        case .closed:  return .secondary
        }
    }

    private func timerLabel(for status: AuctionStatus) -> String {
        switch status {
        case .live:    return "Time Left"
        case .upcoming: return "Starts In"
        case .closed:  return "Auction Status"
        }
    }
}

#Preview {
    Group {
        VehicleCard(vehicle: Vehicle(
            id: UUID(),
            vin: "TEST12345678",
            year: 2025,
            make: "Mazda",
            model: "CX-5",
            trim: "Turbo",
            bodyStyle: "SUV",
            exteriorColor: "Blue",
            interiorColor: "Light Grey",
            engine: "2.5L I4",
            transmission: "automatic",
            drivetrain: "FWD",
            odometerKm: 24534,
            fuelType: "gasoline",
            conditionGrade: 4.0,
            conditionReport: "Very clean.",
            damageNotes: [],
            titleStatus: "clean",
            province: "Ontario",
            city: "Mississauga",
            auctionStart: Date(),
            startingBid: 20500,
            reservePrice: 29000,
            buyNowPrice: 34000,
            images: ["https://placehold.co/800x600/1a1a2e/eaeaea?text=2025+Mazda+CX-5+Photo+1"],
            sellingDealership: "Highway 7 Auto Sales",
            lot: "A-0001",
            currentBid: 21000,
            bidCount: 11
        ))
        .padding()
        .background(Color(uiColor: .systemGroupedBackground))
    }
}
