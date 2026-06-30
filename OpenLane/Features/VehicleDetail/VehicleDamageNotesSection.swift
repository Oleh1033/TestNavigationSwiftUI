//
//  VehicleDamageNotesSection.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-29.
//

import SwiftUI

struct VehicleDamageNotesSection: View {
    let vehicle: Vehicle

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reported Damage / Wear")
                .font(.headline)

            if vehicle.damageNotes.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                    Text("No major cosmetic damage or mechanical issues reported.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(vehicle.damageNotes, id: \.self) { note in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .padding(.top, 2)
                            Text(note)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

#Preview("With damage") {
    VehicleDamageNotesSection(vehicle: Vehicle(
        id: UUID(), vin: "1HGCM82633A123456", year: 2022, make: "Ford", model: "F-150",
        trim: "XLT", bodyStyle: "Truck", exteriorColor: "Silver", interiorColor: "Grey",
        engine: "3.5L V6", transmission: "automatic", drivetrain: "4WD", odometerKm: 54000,
        fuelType: "gasoline", conditionGrade: 2.8, conditionReport: "Some wear.",
        damageNotes: ["Rear bumper scratch", "Small dent on driver door"],
        titleStatus: "clean", province: "Alberta", city: "Calgary",
        auctionStart: Date(), startingBid: 35000, reservePrice: nil, buyNowPrice: nil,
        images: [], sellingDealership: "Prairie Motors", lot: "C-010", currentBid: nil, bidCount: 0
    ))
    .padding()
}

#Preview("No damage") {
    VehicleDamageNotesSection(vehicle: Vehicle(
        id: UUID(), vin: "2T1BURHE0JC043821", year: 2024, make: "Toyota", model: "Corolla",
        trim: "LE", bodyStyle: "Sedan", exteriorColor: "Blue", interiorColor: "Black",
        engine: "2.0L I4", transmission: "automatic", drivetrain: "FWD", odometerKm: 8000,
        fuelType: "gasoline", conditionGrade: 4.8, conditionReport: "Pristine.", damageNotes: [],
        titleStatus: "clean", province: "BC", city: "Vancouver",
        auctionStart: Date(), startingBid: 24000, reservePrice: nil, buyNowPrice: nil,
        images: [], sellingDealership: "Pacific Auto", lot: "A-001", currentBid: nil, bidCount: 0
    ))
    .padding()
}
