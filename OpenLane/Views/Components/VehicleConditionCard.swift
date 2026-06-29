//
//  VehicleConditionCard.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-29.
//

import SwiftUI

struct VehicleConditionCard: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Vehicle Condition")
                .font(.headline)

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .center) {
                    Text(vehicle.formattedGrade)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(gradeColor)

                    Text("Grade / 5.0")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .bold()
                }
                .frame(width: 80, height: 80)
                .background(gradeColor.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Condition Report")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    Text(vehicle.conditionReport)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineLimit(nil)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var gradeColor: Color {
        switch vehicle.conditionGrade {
        case 4...: return .green
        case 3...: return .blue
        case 2...: return .orange
        default:   return .red
        }
    }
}

#Preview {
    VehicleConditionCard(vehicle: Vehicle(
        id: UUID(), vin: "1HGCM82633A123456", year: 2025, make: "Honda", model: "Accord",
        trim: "Sport", bodyStyle: "Sedan", exteriorColor: "Pearl White", interiorColor: "Black",
        engine: "1.5L Turbo", transmission: "automatic", drivetrain: "FWD", odometerKm: 18000,
        fuelType: "gasoline", conditionGrade: 4.2, conditionReport: "Very clean vehicle, no visible defects.",
        damageNotes: [], titleStatus: "clean", province: "Ontario", city: "Toronto",
        auctionStart: Date(), startingBid: 22000, reservePrice: nil, buyNowPrice: nil,
        images: [], sellingDealership: "Metro Auto", lot: "B-002", currentBid: nil, bidCount: 0
    ))
    .padding()
}
