//
//  GroupDetailViewModel.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import Foundation
import Photos
import UIKit
import Combine   // <-- required for @Published / ObservableObject

@MainActor
final class GroupDetailViewModel: ObservableObject {
    @Published private(set) var assets: [PHAsset] = []

    let title: String
    private let assetIDs: [String]
    private let library: PhotoLibraryService

    init(title: String, assetIDs: [String], library: PhotoLibraryService) {
        self.title = title
        self.assetIDs = assetIDs
        self.library = library
        loadAssets()
    }

    private func loadAssets() {
        guard !assetIDs.isEmpty else {
            self.assets = []
            return
        }
        let fetch = PHAsset.fetchAssets(withLocalIdentifiers: assetIDs, options: nil)
        var out: [PHAsset] = []
        out.reserveCapacity(fetch.count)
        fetch.enumerateObjects { asset, _, _ in out.append(asset) }

        // Preserve the incoming order
        let byID = Dictionary(uniqueKeysWithValues: out.map { ($0.localIdentifier, $0) })
        self.assets = assetIDs.compactMap { byID[$0] }
    }

    func requestThumbnail(for asset: PHAsset, size: CGSize, completion: @escaping (UIImage?) -> Void) {
        library.requestThumbnail(for: asset, target: size, completion: completion)
    }
}
