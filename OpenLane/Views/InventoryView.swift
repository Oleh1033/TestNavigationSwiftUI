//
//  InventoryView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct InventoryView: View {
    @State private var viewModel = InventoryViewModel()
    @State private var showFiltersSheet = false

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
                    } else if viewModel.filteredVehicles.isEmpty {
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
        !viewModel.searchText.isEmpty
    }

    private func clearFilters() {
        viewModel.selectedMakeFilter = nil
        viewModel.selectedBodyStyleFilter = nil
        viewModel.selectedStatusFilter = nil
        viewModel.searchText = ""
    }

    // MARK: - Scroll View List
    private var inventoryScrollView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.filteredVehicles) { vehicle in
                    NavigationLink(destination: VehicleDetailView(vehicle: vehicle, onBidSuccess: { updatedVehicle in
                        // Reactive state update: updates the VM's array directly!
                        viewModel.updateVehicle(updatedVehicle)
                    })) {
                        VehicleCard(vehicle: vehicle)
                            .contentShape(Rectangle()) // makes entire card area tappable
                    }
                    .buttonStyle(PlainButtonStyle()) // disables standard NavigationLink blue text/fade styling
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .refreshable {
            await viewModel.loadVehicles()
        }
    }
}

#Preview {
    InventoryView()
}
