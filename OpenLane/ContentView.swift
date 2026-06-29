//
//  ContentView.swift
//  OpenLane
//
//  Created by Oleh on 2026-06-26.
//

import SwiftUI

/// Composition root: builds the session store and the inventory view model,
/// then injects them down. Holding them in `@State` keeps them alive for the
/// whole session.
struct ContentView: View {
    @State private var viewModel = InventoryViewModel(activity: BidActivityStore(), service: MockVehicleService.shared)

//    init() {
//        _viewModel = State(wrappedValue: InventoryViewModel(activity: BidActivityStore(), service: MockVehicleService.shared))
//    }

    var body: some View {
        InventoryView(viewModel: viewModel)
    }
}

#Preview {
    ContentView()
}
