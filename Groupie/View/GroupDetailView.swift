//
//  GroupDetailView.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import SwiftUI
import Photos
import UIKit

struct GroupDetailView: View {
    @ObservedObject var viewModel: GroupDetailViewModel
    @State private var gridWidth: CGFloat = 0
    @State private var searchText = ""
    
    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 120), spacing: 12)]
    }
    
    private var filteredAssets: [PHAsset] {
        if searchText.isEmpty {
            return viewModel.assets
        } else {
            return viewModel.assets.filter { _ in
                // For now, we'll just return all assets since we don't have metadata to search
                // In a real app, you might search by creation date, location, etc.
                true
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with count
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(filteredAssets.count) Photos")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("in \(viewModel.title) group")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemGroupedBackground))
            
            // Grid
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(filteredAssets.enumerated()), id: \.element.localIdentifier) { idx, asset in
                        ThumbnailCell(asset: asset) { img in
                            ZStack {
                                Image(uiImage: img ?? UIImage())
                                    .resizable()
                                    .aspectRatio(1, contentMode: .fill)
                                    .frame(height: 120)
                                    .clipped()
                                    .background(Color.secondary.opacity(0.1))
                                    .cornerRadius(12)
                                
                                // Overlay with subtle shadow
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
                            }
                        }
                        .scaleEffect(1.0)
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                let detail = ImageDetailView(assetIDs: viewModel.assets.map { $0.localIdentifier },
                                                             startIndex: idx,
                                                             library: PhotoLibraryService())
                                let host = UIHostingController(rootView: detail)
                                topMostNavController()?.pushViewController(host, animated: true)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
        }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
    }

    // Helper to push from SwiftUI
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

private struct ThumbnailCell<Content: View>: View {
    let asset: PHAsset
    var builder: (UIImage?) -> Content
    @State private var image: UIImage? = nil
    @State private var isLoading = true
    let size = CGSize(width: 240, height: 240)

    init(asset: PHAsset, @ViewBuilder builder: @escaping (UIImage?) -> Content) {
        self.asset = asset
        self.builder = builder
    }

    var body: some View {
        ZStack {
            builder(image)
            
            if isLoading {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.secondary.opacity(0.1))
                    .frame(height: 120)
                    .overlay(
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .secondary))
                            .scaleEffect(0.8)
                    )
            }
        }
        .onAppear {
            loadImage()
        }
    }
    
    private func loadImage() {
        isLoading = true
        let svc = PHCachingImageManager()
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic
        opts.resizeMode = .fast
        opts.isSynchronous = false
        opts.isNetworkAccessAllowed = true
        
        svc.requestImage(for: asset,
                         targetSize: size,
                         contentMode: .aspectFill,
                         options: opts) { img, _ in
            DispatchQueue.main.async {
                withAnimation(.easeInOut(duration: 0.3)) {
                    self.image = img
                    self.isLoading = false
                }
            }
        }
    }
}
