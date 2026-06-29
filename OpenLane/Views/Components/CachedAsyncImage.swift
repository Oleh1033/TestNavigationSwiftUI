//
//  CachedAsyncImage.swift
//  OpenLane
//
//  Created by Antigravity on 2026-06-28.
//

import SwiftUI
import UIKit

/// Thread-safe in-memory cache for UIImages.
public final class ImageCache: @unchecked Sendable {
    public static let shared = ImageCache()
    private let cache = NSCache<NSURL, UIImage>()
    
    private init() {
        cache.countLimit = 100 // Cache up to 100 images in memory
    }
    
    public func get(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }
    
    public func set(_ image: UIImage, for url: URL) {
        cache.setObject(image, forKey: url as NSURL)
    }
}

/// A SwiftUI view wrapper that performs synchronous cache checking on render
/// and falls back to asynchronous loading using Task.
public struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    private let url: URL?
    private let content: (Image) -> Content
    private let placeholder: () -> Placeholder
    
    @State private var uiImage: UIImage? = nil
    
    public init(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
    }
    
    public var body: some View {
        let displayImage = uiImage ?? (url.flatMap { ImageCache.shared.get(for: $0) })
        
        return ZStack {
            placeholder()
                .opacity(displayImage == nil ? 1 : 0)
            
            if let displayImage = displayImage {
                content(Image(uiImage: displayImage))
                    .transition(.opacity)
            }
        }
        .animation(.default, value: displayImage != nil)
        .task {
            await loadImage()
        }
        .onAppear {
            if let displayImage = displayImage, uiImage == nil {
                uiImage = displayImage
            }
        }
    }
    
    @MainActor
    private func loadImage() async {
        guard let url = url else { return }
        
        // Double check cache before performing request
        if let cachedImage = ImageCache.shared.get(for: url) {
            self.uiImage = cachedImage
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let downloadedImage = UIImage(data: data) {
                ImageCache.shared.set(downloadedImage, for: url)
                self.uiImage = downloadedImage
            }
        } catch {
            // Silently fail: placeholder remains
        }
    }
}
