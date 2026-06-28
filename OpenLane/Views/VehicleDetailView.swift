//
//  VehicleDetailView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct VehicleDetailView: View {
    @State private var viewModel: VehicleDetailViewModel
    let onBidSuccess: (Vehicle) -> Void
    @State private var showBidSheet = false
    private let activity: BidActivityStore

    init(vehicle: Vehicle, activity: BidActivityStore, onBidSuccess: @escaping (Vehicle) -> Void) {
        self.onBidSuccess = onBidSuccess
        self.activity = activity
        self._viewModel = State(wrappedValue: VehicleDetailViewModel(vehicle: vehicle, activity: activity))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // MARK: - Image Gallery Carousel
                    imageCarousel
                        .frame(height: 250)
                    
                    VStack(alignment: .leading, spacing: 20) {
                        // MARK: - Title & Basic Stats
                        titleHeader
                        
                        Divider()
                        
                        // MARK: - Auction Timer Banner
                        auctionTimerBanner

                        // MARK: - Buy Now Banner
                        buyNowBanner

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
            bottomActionBar
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor) // Hides "Back" text in iOS 16+ for cleaner title
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                FavoriteButton(id: viewModel.vehicle.id)
            }
        }
        .sheet(isPresented: $showBidSheet) {
            BidSheetView(viewModel: viewModel, onBidSuccess: onBidSuccess)
        }
    }

    // MARK: - Image Carousel
    private var imageCarousel: some View {
        TabView {
            if viewModel.vehicle.images.isEmpty {
                placeholderImage
            } else {
                ForEach(viewModel.vehicle.images, id: \.self) { imageUrl in
                    AsyncImage(url: URL(string: imageUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 250)
                                .clipped()
                        case .failure, .empty:
                            placeholderImage
                        @unknown default:
                            EmptyView()
                        }
                    }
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
    private var titleHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                Text(viewModel.vehicle.displayTitle)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                
                Spacer()
                
                StatusBadge(status: viewModel.vehicle.auctionStatus)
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
    private var auctionTimerBanner: some View {
        HStack {
            if viewModel.vehicle.auctionStatus == .live {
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
            } else if viewModel.vehicle.auctionStatus == .upcoming {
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
        .background(timerBannerBgColor.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Buy Now Banner
    @ViewBuilder
    private var buyNowBanner: some View {
        if let buyNow = viewModel.vehicle.buyNowPrice {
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

    private var timerBannerBgColor: Color {
        switch viewModel.vehicle.auctionStatus {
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
    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(spacing: 16) {
                // Bid Info
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.vehicle.auctionStatus == .closed ? "Final Bid" : "Current Bid")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    
                    let currentAmount = viewModel.vehicle.currentBid ?? viewModel.vehicle.startingBid
                    Text(currentAmount.formatted(.currency(code: "USD").precision(.fractionLength(0))))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(bottomPriceColor)
                    
                    Text(viewModel.vehicle.bidCount == 0 ? "No bids yet" : "\(viewModel.vehicle.bidCount) bids placed")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let participation = activity.participation(for: viewModel.vehicle) {
                        BidActivityBadge(participation: participation)
                    }

                    ReserveStatusLabel(vehicle: viewModel.vehicle)
                }
                
                Spacer()
                
                // Bid Button
                Button(action: {
                    showBidSheet = true
                }) {
                    Text(bidButtonTitle)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(bidButtonColor)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!canUseBottomAction)
                .frame(width: 180)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .background(Color(uiColor: .systemBackground))
        }
    }


    private var bottomPriceColor: Color {
        viewModel.vehicle.auctionStatus == .closed ? .secondary : .primary
    }

    /// The bottom button is actionable for live auctions (bidding) and for any
    /// auction that still offers Buy Now (e.g. an upcoming pre-sale purchase).
    private var canUseBottomAction: Bool {
        viewModel.vehicle.auctionStatus == .live || viewModel.vehicle.isBuyNowAvailable
    }

    private var bidButtonTitle: String {
        switch viewModel.vehicle.auctionStatus {
        case .live:
            return "Place Bid"
        case .upcoming:
            return viewModel.vehicle.isBuyNowAvailable ? "Buy Now" : "Starts Soon"
        case .closed:
            return "Auction Closed"
        }
    }

    private var bidButtonColor: Color {
        switch viewModel.vehicle.auctionStatus {
        case .live:
            return .blue
        case .upcoming:
            return viewModel.vehicle.isBuyNowAvailable ? .green : .blue.opacity(0.4)
        case .closed:
            return .secondary.opacity(0.4)
        }
    }
}

#Preview {
    NavigationStack {
        VehicleDetailView(vehicle: Vehicle(
            id: UUID(),
            vin: "CG2UAF4T8LRBBVWJY",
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
            conditionReport: "Very clean vehicle inside and out.",
            damageNotes: ["Minor cosmetic scratches"],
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
        ), activity: BidActivityStore(), onBidSuccess: { _ in })
    }
    .environment(BidActivityStore())
}
