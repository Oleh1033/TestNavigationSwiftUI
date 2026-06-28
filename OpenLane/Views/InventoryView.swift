//
//  InventoryView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct InventoryView: View {
    @State private var viewModel = InventoryViewModel()
    @State private var activity = BidActivityStore()
    @State private var showFiltersSheet = false
    @State private var showSavedOnly = false

    /// Vehicles after VM filtering, then the view-level "Saved" toggle (favorites
    /// live in the session store, not the inventory VM).
    private var displayedVehicles: [Vehicle] {
        let base = viewModel.filteredVehicles
        return showSavedOnly ? base.filter { activity.isFavorite($0.id) } : base
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Horizontal Filter Badges Bar
                filterQuickBar
                    .padding(.vertical, 8)
                    .background(Color(uiColor: .systemGroupedBackground))
                
                Divider()

                ZStack {
                    // Gray background matching system lists
                    Color(uiColor: .systemGroupedBackground)
                        .ignoresSafeArea()

                    if viewModel.isLoading && viewModel.vehicles.isEmpty {
                        loadingView
                    } else if let errorMessage = viewModel.errorMessage, viewModel.vehicles.isEmpty {
                        errorView(message: errorMessage)
                    } else if displayedVehicles.isEmpty {
                        emptyStateView
                    } else {
                        inventoryScrollView
                    }
                }
            }
            .navigationTitle("OpenLane Auctions")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $viewModel.searchText, prompt: "Search make, model, year, trim...")
            .task {
                await viewModel.loadVehicles()
            }
        }
        .environment(activity)
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading auction inventory...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Error View
    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 44))
                .foregroundStyle(.red)
            Text("Failed to load inventory")
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Retry") {
                Task {
                    await viewModel.loadVehicles()
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "car.2.fill")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("No vehicles match your search")
                .font(.headline)
            Text("Try refining your search terms or clearing active filters.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            if filtersAreActive {
                Button("Clear Filters") {
                    clearFilters()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - Filter Quick Bar
    private var filterQuickBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                // Status Filter Button
                Menu {
                    Button("All Statuses", action: { viewModel.selectedStatusFilter = nil })
                    ForEach(AuctionStatus.allCases, id: \.self) { status in
                        Button(status.rawValue) { viewModel.selectedStatusFilter = status }
                    }
                } label: {
                    filterBadgeLabel(
                        title: viewModel.selectedStatusFilter?.rawValue ?? "All Statuses",
                        isActive: viewModel.selectedStatusFilter != nil
                    )
                }

                // Make Filter Button
                Menu {
                    Button("All Makes", action: { viewModel.selectedMakeFilter = nil })
                    ForEach(viewModel.availableMakes, id: \.self) { make in
                        Button(make) { viewModel.selectedMakeFilter = make }
                    }
                } label: {
                    filterBadgeLabel(
                        title: viewModel.selectedMakeFilter ?? "All Makes",
                        isActive: viewModel.selectedMakeFilter != nil
                    )
                }

                // Body Style Filter Button
                Menu {
                    Button("All Body Styles", action: { viewModel.selectedBodyStyleFilter = nil })
                    ForEach(viewModel.availableBodyStyles, id: \.self) { style in
                        Button(style) { viewModel.selectedBodyStyleFilter = style }
                    }
                } label: {
                    filterBadgeLabel(
                        title: viewModel.selectedBodyStyleFilter ?? "All Body Styles",
                        isActive: viewModel.selectedBodyStyleFilter != nil
                    )
                }

                // Saved / Watchlist toggle
                Button(action: { showSavedOnly.toggle() }) {
                    HStack(spacing: 4) {
                        Image(systemName: showSavedOnly ? "heart.fill" : "heart")
                        Text(activity.favoritesCount > 0 ? "Saved (\(activity.favoritesCount))" : "Saved")
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(showSavedOnly ? Color.red : Color(uiColor: .tertiarySystemGroupedBackground))
                    .foregroundStyle(showSavedOnly ? .white : .primary)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(showSavedOnly ? Color.red : Color(uiColor: .separator), lineWidth: 0.5)
                    )
                }

                // Clear Filters indicator
                if filtersAreActive {
                    Button(action: { clearFilters() }) {
                        HStack(spacing: 4) {
                            Text("Clear")
                            Image(systemName: "xmark.circle.fill")
                        }
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.1))
                        .foregroundStyle(.red)
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private func filterBadgeLabel(title: String, isActive: Bool) -> some View {
        HStack(spacing: 4) {
            Text(title)
            Image(systemName: "chevron.down")
                .font(.system(size: 10))
        }
        .font(.caption)
        .fontWeight(.semibold)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isActive ? Color.blue : Color(uiColor: .tertiarySystemGroupedBackground))
        .foregroundStyle(isActive ? .white : .primary)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(isActive ? Color.blue : Color(uiColor: .separator), lineWidth: 0.5)
        )
    }

    private var filtersAreActive: Bool {
        viewModel.selectedMakeFilter != nil ||
        viewModel.selectedBodyStyleFilter != nil ||
        viewModel.selectedStatusFilter != nil ||
        showSavedOnly ||
        !viewModel.searchText.isEmpty
    }

    private func clearFilters() {
        viewModel.selectedMakeFilter = nil
        viewModel.selectedBodyStyleFilter = nil
        viewModel.selectedStatusFilter = nil
        showSavedOnly = false
        viewModel.searchText = ""
    }

    // MARK: - Scroll View List
    private var inventoryScrollView: some View {
        ScrollView {
            resultsSortBar

            LazyVStack(spacing: 16) {
                ForEach(displayedVehicles) { vehicle in
                    // The heart is overlaid on top of (and outside) the
                    // NavigationLink so tapping it toggles the watchlist instead
                    // of pushing the detail screen.
                    ZStack(alignment: .topTrailing) {
                        NavigationLink(destination: VehicleDetailView(vehicle: vehicle, activity: activity, onBidSuccess: { updatedVehicle in
                            // Reactive state update: updates the VM's array directly!
                            viewModel.updateVehicle(updatedVehicle)
                        })) {
                            VehicleCard(vehicle: vehicle)
                                .contentShape(Rectangle()) // makes entire card area tappable
                        }
                        .buttonStyle(PlainButtonStyle()) // disables standard NavigationLink blue text/fade styling

                        FavoriteButton(id: vehicle.id, overlay: true)
                            .padding(10)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .refreshable {
            await viewModel.loadVehicles()
        }
    }

    // MARK: - Results / Sort Bar
    private var resultsSortBar: some View {
        HStack {
            Text("Showing \(displayedVehicles.count) vehicles")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Menu {
                ForEach(InventoryViewModel.SortOption.allCases) { option in
                    Button(action: { viewModel.sortOption = option }) {
                        if viewModel.sortOption == option {
                            Label(option.rawValue, systemImage: "checkmark")
                        } else {
                            Text(option.rawValue)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text("Sort: \(viewModel.sortOption.rawValue)")
                }
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
}

#Preview {
    InventoryView()
}
