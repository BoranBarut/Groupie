//
//  ImageDetailView.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import SwiftUI
import Photos
import UIKit

struct ImageDetailView: View {
    let assetIDs: [String]
    @State var currentIndex: Int
    @State private var showControls = true
    let library: PhotoLibraryService

    init(assetIDs: [String], startIndex: Int, library: PhotoLibraryService) {
        self.assetIDs = assetIDs
        self._currentIndex = State(initialValue: max(0, min(startIndex, assetIDs.count - 1)))
        self.library = library
    }

    var body: some View {
        ZStack {
            // Main image view
            TabView(selection: $currentIndex) {
                ForEach(assetIDs.indices, id: \.self) { idx in
                    FullImageCell(assetID: assetIDs[idx], library: library)
                        .tag(idx)
                        .ignoresSafeArea()
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(Color.black)
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showControls.toggle()
                }
            }
            
            // Controls overlay
            VStack {
                if showControls {
                    // Top controls
                    HStack {
                        Button(action: {
                            // Close action
                            topMostNavController()?.popViewController(animated: true)
                        }) {
                            Image(systemName: "xmark")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding(12)
                                .background(Color.black.opacity(0.5))
                                .clipShape(Circle())
                        }
                        
                        Spacer()
                        
                        // Image counter
                        Text("\(currentIndex + 1) of \(assetIDs.count)")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }
                
                Spacer()
                
                // Bottom page indicator
                if showControls {
                    HStack(spacing: 8) {
                        ForEach(assetIDs.indices, id: \.self) { idx in
                            Circle()
                                .fill(idx == currentIndex ? Color.white : Color.white.opacity(0.4))
                                .frame(width: 8, height: 8)
                                .scaleEffect(idx == currentIndex ? 1.2 : 1.0)
                                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: currentIndex)
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarHidden(true)
        .onChange(of: currentIndex) { _ in
            // Haptic feedback on page change
            let impactFeedback = UIImpactFeedbackGenerator(style: .light)
            impactFeedback.impactOccurred()
        }
    }
    
    // Helper to get navigation controller
    private func topMostNavController(_ base: UIViewController? = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.keyWindow }
        .first?.rootViewController) -> UINavigationController? {
        if let nav = base as? UINavigationController {
            return nav
        } else if let tab = base as? UITabBarController {
            return topMostNavController(tab.selectedViewController)
        } else if let presented = base?.presentedViewController {
            return topMostNavController(presented)
        } else if let nav = base?.navigationController {
            return nav
        }
        return nil
    }
}

private struct FullImageCell: View {
    let assetID: String
    let library: PhotoLibraryService
    @State private var image: UIImage? = nil
    @State private var isLoading = true
    @State private var loadError = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if let img = image {
                GeometryReader { geo in
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .transition(.opacity.combined(with: .scale))
                }
            } else if loadError {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.6))
                    
                    Text("Failed to load image")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    Button("Retry") {
                        loadError = false
                        isLoading = true
                        load()
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.2))
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            } else {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.2)
                    
                    Text("Loading...")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
        .onAppear {
            if image == nil && !loadError {
                load()
            }
        }
    }

    private func load() {
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [assetID], options: nil)
        guard let asset = fetch.firstObject else { 
            DispatchQueue.main.async {
                self.loadError = true
                self.isLoading = false
            }
            return 
        }
        
        library.requestFullImage(for: asset) { img in
            DispatchQueue.main.async {
                if let img = img {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        self.image = img
                        self.isLoading = false
                    }
                } else {
                    self.loadError = true
                    self.isLoading = false
                }
            }
        }
    }
}
