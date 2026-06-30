//
//  InventoryView.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-27.
//

import SwiftUI

struct InventoryView: View {
    @Bindable var viewModel: InventoryViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                InventoryFilterBar(viewModel: viewModel)
                    .padding(.vertical, 8)
                    .background(Color(uiColor: .systemGroupedBackground))

                Divider()

                ZStack {
                    Color(uiColor: .systemGroupedBackground)
                        .ignoresSafeArea()

                    if viewModel.isLoading && viewModel.vehicles.isEmpty {
                        InventoryLoadingView()
                    } else if let message = viewModel.errorMessage, viewModel.vehicles.isEmpty {
                        InventoryErrorView(message: message) {
                            await viewModel.loadVehicles()
                        }
                    } else if viewModel.filteredVehicles.isEmpty {
                        InventoryEmptyStateView(
                            filtersAreActive: viewModel.filtersAreActive,
                            onClear: viewModel.clearFilters
                        )
                    } else {
                        InventoryList(viewModel: viewModel)
                    }
                }
            }
            .navigationTitle("OpenLane Auctions")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.searchText, prompt: "Search make, model, year, trim...")
            .navigationDestination(for: Vehicle.self) { vehicle in
                VehicleDetailView(viewModel: viewModel.makeDetailViewModel(for: vehicle))
            }
            .task {
                await viewModel.loadVehicles()
            }
        }
    }
}

// MARK: - Loading

private struct InventoryLoadingView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading auction inventory...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Error

private struct InventoryErrorView: View {
    let message: String
    let onRetry: () async -> Void

    var body: some View {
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
                Task { await onRetry() }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - Empty State

private struct InventoryEmptyStateView: View {
    let filtersAreActive: Bool
    let onClear: () -> Void

    var body: some View {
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
                Button("Clear Filters", action: onClear)
                    .buttonStyle(.bordered)
            }
        }
    }
}

// MARK: - Filter Badge

private struct FilterBadge: View {
    let title: String
    let isActive: Bool

    var body: some View {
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
}

// MARK: - Filter Bar

private struct InventoryFilterBar: View {
    @Bindable var viewModel: InventoryViewModel

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                Menu {
                    Button("All Statuses") { viewModel.statusFilterSelected(nil) }
                    ForEach(AuctionStatus.allCases, id: \.self) { status in
                        Button(status.displayName) { viewModel.statusFilterSelected(status) }
                    }
                } label: {
                    FilterBadge(
                        title: viewModel.selectedStatusFilter?.displayName ?? "All Statuses",
                        isActive: viewModel.selectedStatusFilter != nil
                    )
                }

                Menu {
                    Button("All Makes") { viewModel.makeFilterSelected(nil) }
                    ForEach(viewModel.availableMakes, id: \.self) { make in
                        Button(make) { viewModel.makeFilterSelected(make) }
                    }
                } label: {
                    FilterBadge(
                        title: viewModel.selectedMakeFilter ?? "All Makes",
                        isActive: viewModel.selectedMakeFilter != nil
                    )
                }

                Menu {
                    Button("All Body Styles") { viewModel.bodyStyleFilterSelected(nil) }
                    ForEach(viewModel.availableBodyStyles, id: \.self) { style in
                        Button(style) { viewModel.bodyStyleFilterSelected(style) }
                    }
                } label: {
                    FilterBadge(
                        title: viewModel.selectedBodyStyleFilter ?? "All Body Styles",
                        isActive: viewModel.selectedBodyStyleFilter != nil
                    )
                }

                Button { viewModel.savedOnlyToggled() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: viewModel.showSavedOnly ? "heart.fill" : "heart")
                        Text(viewModel.favoritesCount > 0 ? "Saved (\(viewModel.favoritesCount))" : "Saved")
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(viewModel.showSavedOnly ? Color.red : Color(uiColor: .tertiarySystemGroupedBackground))
                    .foregroundStyle(viewModel.showSavedOnly ? .white : .primary)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(viewModel.showSavedOnly ? Color.red : Color(uiColor: .separator), lineWidth: 0.5)
                    )
                }

                if viewModel.filtersAreActive {
                    Button { viewModel.clearFilters() } label: {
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
}

// MARK: - Sort Bar

private struct InventorySortBar: View {
    let count: Int
    let sortOption: InventoryViewModel.SortOption
    let onSortChanged: (InventoryViewModel.SortOption) -> Void

    var body: some View {
        HStack {
            Text("Showing \(count) vehicles")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Picker("Sort", selection: Binding(get: { sortOption }, set: { onSortChanged($0) })) {
                ForEach(InventoryViewModel.SortOption.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.menu)
            .font(.caption)
            .fontWeight(.semibold)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
}

// MARK: - List

private struct InventoryList: View {
    @Bindable var viewModel: InventoryViewModel

    var body: some View {
        List {
            InventorySortBar(
                count: viewModel.filteredVehicles.count,
                sortOption: viewModel.sortOption,
                onSortChanged: viewModel.sortOptionSelected
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets())

            ForEach(viewModel.filteredVehicles) { vehicle in
                ZStack(alignment: .topTrailing) {
                    VehicleCard(vehicle: vehicle, participation: viewModel.participation(for: vehicle))
                        .contentShape(Rectangle())
                        .background {
                            NavigationLink(value: vehicle) { EmptyView() }
                        }

                    FavoriteButton(isFavorite: viewModel.isFavorite(vehicle.id), overlay: true) {
                        viewModel.toggleFavorite(vehicle.id)
                    }
                    .padding(8)
                }
                .listRowBackground(Color(uiColor: .systemGroupedBackground))
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
        }
        .listStyle(.plain)
        .background(Color(uiColor: .systemGroupedBackground))
        .refreshable {
            await viewModel.loadVehicles()
        }
    }
}
