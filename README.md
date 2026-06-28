# OpenLane Auctions (iOS)

A modern, native iOS prototype of a buyer-side vehicle auction platform. Built with **SwiftUI**, Swift's structured concurrency, and modern Swift 5.9+ features.

This application has been architected to adhere strictly to the principles of **Clean Architecture**, **SOLID**, and modern thread-safety patterns.

---

## 🏗 Architectural Overview

The application utilizes a decoupled, unidirectional data-flow layout separating responsibilities cleanly across layers:

```
┌────────────────────────────────────────────────────────┐
│                        UI Layer                        │
│          SwiftUI Views (InventoryView, DetailView)     │
└───────────────────────────┬────────────────────────────┘
                            │ (observes state changes)
┌───────────────────────────▼────────────────────────────┐
│                    Presentation Layer                  │
│       ViewModels (MainActor-isolated, @Observable)    │
└───────────────────────────┬────────────────────────────┘
                            │ (calls abstract protocols)
┌───────────────────────────▼────────────────────────────┐
│                       Domain Layer                     │
│    Entities (Vehicle model - Sendable & Clock-Pure)    │
└───────────────────────────▲────────────────────────────┘
                            │ (supplies data models)
┌───────────────────────────┴────────────────────────────┐
│                        Data Layer                      │
│     Services (MockVehicleService Actor, Stores)        │
└────────────────────────────────────────────────────────┘
```

### 1. Domain (Entities & Models)
* **[Vehicle](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/Models/Vehicle.swift):** Exposes core vehicle parameters. Conforms explicitly to `Sendable` to safely bridge across concurrency boundaries.
* **Temporal Purity:** The model is entirely decoupled from the system clock (`Date()`). Normalized scheduling dates are stored as immutable constants, and status queries (e.g. `auctionStatus(at:)`, `reserveState(at:)`) accept an explicit anchor date. This facilitates 100% deterministic unit testing.

### 2. Presentation (MVVM + Observation)
* ViewModels ([InventoryViewModel](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/ViewModels/InventoryViewModel.swift) and [VehicleDetailViewModel](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/ViewModels/VehicleDetailViewModel.swift)) are isolated to the `@MainActor` to prevent main-thread safety violations.
* Leverages Swift 5.9's `@Observable` macro to streamline view updates without the overhead of Combine's `@Published`.
* Enforces explicit **Dependency Injection** at the composition root ([ContentView](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/ContentView.swift)) rather than relying on global singletons, making the code test-friendly.

### 3. Data & Services (Actor-Isolated & Reactive)
* **[MockVehicleService](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/Services/MockVehicleService.swift):** Designed as an `actor` to guarantee thread-safe serial writes over the mock database.
* **Reactive Data Sync:** Instead of fragile parent-child callback closures (e.g. `onBidSuccess`), the service broadcasts state changes reactively via an `AsyncStream<Vehicle>`. ViewModels subscribe to this stream and automatically update their arrays, establishing a single source of truth.

---

## ⚡️ Key Engineering & UX Enhancements

### 1. Memory Leak & Task Lifecycle Management
Consuming infinite asynchronous streams via unstructured concurrency (`Task { ... }`) can result in suspended task leaks and lingering continuations on actor instances when views are recycled. We solved this using a thread-safe helper:
* **[TaskReference](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/Services/TaskReference.swift):** An `NSLock`-protected, non-isolated object that wraps a `Task`.
* On ViewModel `deinit`, `updateObserver.cancel()` is called. This safely cancels the task, breaks the stream iteration, and executes the `AsyncStream` `onTermination` handler to remove the subscriber continuation from the service actor.

### 2. Flicker-Free Image Caching (`CachedAsyncImage`)
Standard SwiftUI `AsyncImage` lacks disc/memory caching, leading to redundant network calls and a flickering layout when scrolling. We replaced it with [CachedAsyncImage](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLane/Views/Components/CachedAsyncImage.swift):
* Uses a thread-safe `NSCache` memory cache.
* Performs a synchronous cache lookup inside the SwiftUI rendering `body` *only* if the image state is `nil`.
* Since the check occurs synchronously on first render, cached images appear instantly with **no placeholder flicker**. Subsequent redraws read directly from `@State`, completely eliminating locking overhead.
* Incorporates a smooth cross-fade transition when downloading completes.

### 3. SVG-to-PNG URL Normalization
The prototype dataset contains mock image URLs hosted on `placehold.co` (e.g., `https://placehold.co/800x600/1a1a2e/eaeaea?text=...`). By default, this service responds with SVG vector assets. Because iOS natively fails to decode raw SVG data into `UIImage`, the app previously displayed only grey car placeholders.
* We integrated URL normalization into the `Vehicle` decoding and initializer mapping layer. It automatically inserts `.png` extensions (e.g. `https://placehold.co/.../eaeaea.png?text=...`), enabling native image rendering across the application.

---

## 🧪 Unit Testing

The test suite ([OpenLaneTests](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLaneTests)) has been fully aligned with our architectural standards:
* **Clock-Independent Testing:** Verified dates and statuses inside [VehicleTests](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLaneTests/VehicleTests.swift) relative to a static `TestDates.testAnchor`, making tests immune to system clock drift.
* **Service Mocks:** Implemented stream-supporting mocks in [TestSupport.swift](file:///Users/oleh/Desktop/GIT/OpenLane/OpenLaneTests/TestSupport.swift) to ensure async updates are covered.
* All unit tests pass successfully.

---

## 🚀 How to Run

### Prerequisites
* **Xcode 15.0+**
* **iOS 17.0+ Simulator / Device**
* **Swift 5.9+**

### Building and Running the App
1. Clone the repository.
2. Open `OpenLane.xcodeproj` in Xcode.
3. Select an iOS 17+ Simulator (e.g., iPhone 17 or iPhone 15) or a physical device.
4. Press `Command + R` to build and run.

### Running Unit Tests
* Within Xcode, select the `OpenLane` scheme and press `Command + U`.
* Alternatively, run from the command line using `xcodebuild`:
  ```bash
  xcodebuild -project OpenLane.xcodeproj -scheme OpenLane -sdk iphonesimulator -destination "platform=iOS Simulator,name=iPhone 17" test
  ```
