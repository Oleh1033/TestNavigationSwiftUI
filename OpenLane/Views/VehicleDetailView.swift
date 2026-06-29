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
        // Re-renders exactly twice per lot: when upcoming→live and when live→closed.
        TimelineView(.explicit([viewModel.vehicle.auctionStartDate, viewModel.vehicle.auctionEndDate].sorted())) { context in
            let date = context.date
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // MARK: - Image Gallery Carousel
                        imageCarousel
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
                            specificationsGrid

                            // MARK: - Condition Details
                            conditionCard

                            // MARK: - Damage Notes
                            damageNotesSection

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

    // MARK: - Image Carousel
    private var imageCarousel: some View {
        TabView {
            if viewModel.vehicle.images.isEmpty {
                placeholderImage
            } else {
                ForEach(viewModel.vehicle.images, id: \.self) { imageUrl in
                    CachedAsyncImage(url: URL(string: imageUrl)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 250)
                            .clipped()
                    } placeholder: {
                        placeholderImage
                    }
                    .id(imageUrl)
                }
            }
        }
        .tabViewStyle(.page)
        .background(Color(uiColor: .systemGray6))
    }
    
    private var placeholderImage: some View {
        ZStack {
            Color(uiColor: .systemGray5)
            VStack(spacing: 8) {
                Image(systemName: "car.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.secondary)
                Text("No Photo Available")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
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

    // MARK: - Specifications Grid
    private var specificationsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Specifications")
                .font(.headline)
                .foregroundStyle(.primary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                specItem(label: "Engine", value: viewModel.vehicle.engine, icon: "engine.combustion")
                specItem(label: "Transmission", value: viewModel.vehicle.transmission.capitalized, icon: "gearshape")
                specItem(label: "Drivetrain", value: viewModel.vehicle.drivetrain, icon: "point.topleft.down.to.point.bottomright.curvepath")
                specItem(label: "Fuel Type", value: viewModel.vehicle.fuelType.capitalized, icon: "fuelpump")
                specItem(label: "Title Status", value: viewModel.vehicle.titleStatus.capitalized, icon: "doc.text")
                specItem(label: "Exterior", value: viewModel.vehicle.exteriorColor, icon: "paintpalette")
                specItem(label: "Interior", value: viewModel.vehicle.interiorColor, icon: "paintpalette.fill")
                specItem(label: "VIN", value: viewModel.vehicle.vin, icon: "number")
            }
            
            // VIN Copy Button
            Button(action: {
                UIPasteboard.general.string = viewModel.vehicle.vin
                // Trigger light feedback
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            }) {
                Label("Copy VIN to Clipboard", systemImage: "doc.on.doc")
                    .font(.caption)
                    .foregroundStyle(.blue)
            }
            .padding(.top, 4)
        }
    }

    private func specItem(label: String, value: String, icon: String) -> some View {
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

    // MARK: - Condition Section
    private var conditionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Vehicle Condition")
                .font(.headline)
            
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .center) {
                    Text(viewModel.vehicle.formattedGrade)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(conditionGradeColor)
                    
                    Text("Grade / 5.0")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .bold()
                }
                .frame(width: 80, height: 80)
                .background(conditionGradeColor.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Condition Report")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    
                    Text(viewModel.vehicle.conditionReport)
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

    private var conditionGradeColor: Color {
        let grade = viewModel.vehicle.conditionGrade
        if grade >= 4.0 { return .green }
        if grade >= 3.0 { return .blue }
        if grade >= 2.0 { return .orange }
        return .red
    }

    // MARK: - Damage Notes Section
    private var damageNotesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reported Damage / Wear")
                .font(.headline)
            
            if viewModel.vehicle.damageNotes.isEmpty {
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
                    ForEach(viewModel.vehicle.damageNotes, id: \.self) { note in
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

//#Preview {
//    NavigationStack {
//        VehicleDetailView(viewModel: VehicleDetailViewModel(vehicle: Vehicle(
//            id: UUID(),
//            vin: "CG2UAF4T8LRBBVWJY",
//            year: 2025,
//            make: "Mazda",
//            model: "CX-5",
//            trim: "Turbo",
//            bodyStyle: "SUV",
//            exteriorColor: "Blue",
//            interiorColor: "Light Grey",
//            engine: "2.5L I4",
//            transmission: "automatic",
//            drivetrain: "FWD",
//            odometerKm: 24534,
//            fuelType: "gasoline",
//            conditionGrade: 4.0,
//            conditionReport: "Very clean vehicle inside and out.",
//            damageNotes: ["Minor cosmetic scratches"],
//            titleStatus: "clean",
//            province: "Ontario",
//            city: "Mississauga",
//            auctionStart: Date(),
//            startingBid: 20500,
//            reservePrice: 29000,
//            buyNowPrice: 34000,
//            images: ["https://placehold.co/800x600/1a1a2e/eaeaea?text=2025+Mazda+CX-5+Photo+1"],
//            sellingDealership: "Highway 7 Auto Sales",
//            lot: "A-0001",
//            currentBid: 21000,
//            bidCount: 11
//        ), activity: BidActivityStore()), onBidSuccess: { _ in })
//    }
//}
