//
//  VehicleSpecificationsSection.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-29.
//

import SwiftUI

struct VehicleSpecificationsSection: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Specifications")
                .font(.headline)
                .foregroundStyle(.primary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0) {
                SpecItem(label: "Engine",        value: vehicle.engine,                   icon: "engine.combustion")
                SpecItem(label: "Transmission",  value: vehicle.transmission.capitalized, icon: "gearshape")
                SpecItem(label: "Drivetrain",    value: vehicle.drivetrain,               icon: "point.topleft.down.to.point.bottomright.curvepath")
                SpecItem(label: "Fuel Type",     value: vehicle.fuelType.capitalized,     icon: "fuelpump")
                SpecItem(label: "Title Status",  value: vehicle.titleStatus.capitalized,  icon: "doc.text")
                SpecItem(label: "Exterior",      value: vehicle.exteriorColor,            icon: "paintpalette")
                SpecItem(label: "Interior",      value: vehicle.interiorColor,            icon: "paintpalette.fill")
                SpecItem(label: "VIN",           value: vehicle.vin,                      icon: "number")
            }

            Button {
                UIPasteboard.general.string = vehicle.vin
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Label("Copy VIN to Clipboard", systemImage: "doc.on.doc")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .foregroundStyle(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Spec Item

private struct SpecItem: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(10)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

#Preview {
    VehicleSpecificationsSection(vehicle: Vehicle(
        id: UUID(), vin: "1HGCM82633A123456", year: 2025, make: "Honda", model: "Accord",
        trim: "Sport", bodyStyle: "Sedan", exteriorColor: "Pearl White", interiorColor: "Black",
        engine: "1.5L Turbo", transmission: "automatic", drivetrain: "FWD", odometerKm: 18000,
        fuelType: "gasoline", conditionGrade: 4.2, conditionReport: "Clean.", damageNotes: [],
        titleStatus: "clean", province: "Ontario", city: "Toronto",
        auctionStart: Date(), startingBid: 22000, reservePrice: nil, buyNowPrice: nil,
        images: [], sellingDealership: "Metro Auto", lot: "B-002", currentBid: nil, bidCount: 0
    ))
    .padding()
}
