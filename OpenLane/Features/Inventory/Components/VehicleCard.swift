//
//  VehicleCard.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct VehicleCard: View {
    let vehicle: Vehicle
    var participation: BidParticipation? = nil

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let date = Date()
            let status = vehicle.auctionStatus(at: date)
            let isBuyNowAvailable = vehicle.isBuyNowAvailable(at: date)

            HStack(spacing: 0) {
                VehicleCardImageColumn(vehicle: vehicle, status: status)
                VehicleCardContentColumn(
                    vehicle: vehicle,
                    participation: participation,
                    status: status,
                    isBuyNowAvailable: isBuyNowAvailable,
                    date: date
                )
            }
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - Image Column

private struct VehicleCardImageColumn: View {
    let vehicle: Vehicle
    let status: AuctionStatus

    var body: some View {
        ZStack(alignment: .topLeading) {
            CachedAsyncImage(url: URL(string: vehicle.images.first ?? "")) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color(uiColor: .systemGray5)
                    .overlay {
                        Image(systemName: "car.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(.secondary)
                    }
            }
            .frame(width: 110)
            .frame(maxHeight: .infinity)
            .clipped()

            VStack(alignment: .leading) {
                StatusBadge(status: status)
                    .padding(6)
                Spacer()
                if status != .closed {
                    VehicleCardTimerPill(vehicle: vehicle, status: status)
                        .padding(6)
                }
            }
        }
        .frame(width: 110)
    }
}

// MARK: - Timer Pill

private struct VehicleCardTimerPill: View {
    let vehicle: Vehicle
    let status: AuctionStatus

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: status == .live ? "timer" : "calendar")
                .font(.caption2)
            if status == .live {
                Text(vehicle.auctionEndDate, style: .timer)
                    .font(.caption2)
                    .monospacedDigit()
            } else {
                Text(vehicle.auctionStartDate, style: .relative)
                    .font(.caption2)
            }
        }
        .fontWeight(.semibold)
        .foregroundStyle(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.black.opacity(0.6))
        .clipShape(Capsule())
    }
}

// MARK: - Content Column

private struct VehicleCardContentColumn: View {
    let vehicle: Vehicle
    let participation: BidParticipation?
    let status: AuctionStatus
    let isBuyNowAvailable: Bool
    let date: Date

    var body: some View {
        let hasActivity = participation != nil || vehicle.reserveState(at: date) != nil
        VStack(alignment: .leading, spacing: 0) {
            Text(vehicle.displayTitle)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .padding(.trailing, 36)

            Text([vehicle.displaySubtitle, vehicle.engine, vehicle.drivetrain.uppercased()].joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 2)
                .padding(.trailing, 36)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                HStack(spacing: 4) {
                    Label(vehicle.formattedOdometer, systemImage: "speedometer")
                    Text("·").foregroundStyle(.tertiary)
                    Text(vehicle.displayLocation)
                }
                .lineLimit(1)
                .font(.caption2)
                .foregroundStyle(.secondary)

                Spacer(minLength: 4)

                HStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text(vehicle.formattedGrade)
                        .font(.caption2)
                        .fontWeight(.bold)
                }
            }
            .padding(.top, 3)

            Spacer(minLength: 7)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(priceLabel(for: status))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(vehicle.formattedPrice(vehicle.effectivePrice))
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundStyle(priceColor(for: status))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    if isBuyNowAvailable, let buyNow = vehicle.buyNowPrice {
                        Text("Buy \(vehicle.formattedPrice(buyNow))")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.green)
                    }
                    Text(vehicle.bidCount == 0 ? "No bids" : "\(vehicle.bidCount) bids")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if hasActivity {
                HStack(spacing: 4) {
                    if let participation {
                        BidActivityBadge(participation: participation, compact: true)
                    }
                    ReserveStatusLabel(vehicle: vehicle, date: date, compact: true)
                }
                .lineLimit(1)
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
    }

    private func priceColor(for status: AuctionStatus) -> Color {
        switch status {
        case .live:     return .primary
        case .upcoming: return .blue
        case .closed:   return .secondary
        }
    }

    private func priceLabel(for status: AuctionStatus) -> String {
        if status == .closed { return String(localized: "Final Bid") }
        return vehicle.currentBid != nil ? String(localized: "Current Bid") : String(localized: "Starting Bid")
    }
}

#Preview {
    ScrollView {
        LazyVStack(spacing: 12) {
            VehicleCard(vehicle: Vehicle(
                id: UUID(), vin: "TEST12345678", year: 2025, make: "Mazda", model: "CX-5",
                trim: "Turbo", bodyStyle: "SUV", exteriorColor: "Blue", interiorColor: "Light Grey",
                engine: "2.5L I4", transmission: "automatic", drivetrain: "FWD", odometerKm: 24534,
                fuelType: "gasoline", conditionGrade: 4.0, conditionReport: "Very clean.",
                damageNotes: [], titleStatus: "clean", province: "Ontario", city: "Mississauga",
                auctionStart: Date(), startingBid: 20500, reservePrice: 29000, buyNowPrice: 34000,
                images: ["https://placehold.co/800x600/1a1a2e/eaeaea?text=CX-5.png"],
                sellingDealership: "Highway 7 Auto Sales", lot: "A-0001",
                currentBid: 21000, bidCount: 11,
                auctionStartDate: Date().addingTimeInterval(-3600),
                auctionEndDate: Date().addingTimeInterval(5400)
            ), participation: .highBid(21000))

            VehicleCard(vehicle: Vehicle(
                id: UUID(), vin: "UPCOMING12345", year: 2023, make: "BMW", model: "X5",
                trim: "xDrive40i", bodyStyle: "SUV", exteriorColor: "Black", interiorColor: "Tan",
                engine: "3.0L I6", transmission: "automatic", drivetrain: "AWD", odometerKm: 41200,
                fuelType: "gasoline", conditionGrade: 3.8, conditionReport: "Good condition.",
                damageNotes: [], titleStatus: "clean", province: "BC", city: "Vancouver",
                auctionStart: Date(), startingBid: 48000, reservePrice: nil, buyNowPrice: nil,
                images: [], sellingDealership: "Pacific Motors", lot: "C-042",
                currentBid: nil, bidCount: 0,
                auctionStartDate: Date().addingTimeInterval(7200),
                auctionEndDate: Date().addingTimeInterval(7200 + 3600 * 14)
            ))

            VehicleCard(vehicle: Vehicle(
                id: UUID(), vin: "CLOSED9999999", year: 2021, make: "Ford", model: "F-150",
                trim: "XLT", bodyStyle: "Truck", exteriorColor: "Silver", interiorColor: "Grey",
                engine: "3.5L V6", transmission: "automatic", drivetrain: "4WD", odometerKm: 87000,
                fuelType: "gasoline", conditionGrade: 2.5, conditionReport: "Some wear.",
                damageNotes: ["Rear bumper scratch"], titleStatus: "clean",
                province: "Alberta", city: "Calgary",
                auctionStart: Date(), startingBid: 28000, reservePrice: 32000, buyNowPrice: nil,
                images: [], sellingDealership: "Prairie Auto", lot: "B-017",
                currentBid: 30500, bidCount: 7,
                auctionStartDate: Date().addingTimeInterval(-7200),
                auctionEndDate: Date().addingTimeInterval(-1800)
            ), participation: .outbid(29500))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
    .background(Color(uiColor: .systemGroupedBackground))
}
