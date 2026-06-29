//
//  VehicleMapper.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-29.
//

import Foundation

enum VehicleMapper {

    // MARK: - Public API

    /// Applies all mock-data normalizations to a raw decoded Vehicle:
    /// 1. Remaps `auction_start` dates relative to launch time for a realistic status mix.
    /// 2. Adds `.png` extensions to bare placehold.co image URLs.
    /// 3. Resets bids/bidCount to zero for upcoming lots (pre-auction state).
    static func map(_ raw: Vehicle) -> Vehicle {
        var vehicle = raw
        let (start, end) = normalizeDates(for: raw)
        vehicle.auctionStartDate = start
        vehicle.auctionEndDate = end
        vehicle.images = normalizeImageURLs(raw.images)

        if vehicle.auctionStatus(at: Date()) == .upcoming {
            vehicle.currentBid = nil
            vehicle.bidCount = 0
        }

        return vehicle
    }

    // MARK: - Private helpers

    // The dataset's `auction_start` values are synthetic scheduling data that
    // cluster in early April 2026. We deterministically normalize them around
    // the app's launch time so the prototype always shows a realistic — and
    // stable — mix of live / upcoming / closed auctions with working
    // countdowns, instead of deriving state from a random per-launch hash.
    private enum Schedule {
        /// Captured once per launch so normalized dates stay constant during the
        /// session — countdown timers must not reset on every SwiftUI re-render.
        static let launchDate = Date()

        /// Reference point within the dataset window that maps onto "now". Chosen
        /// (~55% through the window) together with `timeScale` to yield a
        /// realistic mix of live / upcoming / closed auctions.
        static let datasetAnchor: Date = {
            var components = DateComponents()
            components.year = 2026
            components.month = 4
            components.day = 3
            components.hour = 22
            components.timeZone = TimeZone(identifier: "UTC")
            return Calendar(identifier: .gregorian).date(from: components) ?? Date()
        }()

        /// Compresses the ~6.5-day dataset spread around "now" so a healthy
        /// share of auctions are live at any moment (≈63 live / 88 upcoming /
        /// 49 closed for the bundled 200-vehicle dataset).
        static let timeScale = 0.5
    }

    private static func normalizeDates(for vehicle: Vehicle) -> (start: Date, end: Date) {
        let scaledOffset = vehicle.auctionStart.timeIntervalSince(Schedule.datasetAnchor) * Schedule.timeScale
        let start = Schedule.launchDate.addingTimeInterval(scaledOffset)

        let stable = vehicle.vin.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let durationHours = 12 + (stable % 25)
        let end = start.addingTimeInterval(TimeInterval(durationHours * 3600))

        return (start, end)
    }

    private static func normalizeImageURLs(_ urls: [String]) -> [String] {
        urls.map { urlString in
            guard urlString.contains("placehold.co"),
                  let url = URL(string: urlString) else { return urlString }
            let path = url.path
            let hasExtension = path.hasSuffix(".png") || path.hasSuffix(".jpg") ||
                               path.hasSuffix(".jpeg") || path.hasSuffix("/png")
            guard !hasExtension else { return urlString }
            var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            components?.path = path + ".png"
            return components?.url?.absoluteString ?? urlString
        }
    }
}
