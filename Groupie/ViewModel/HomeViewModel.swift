//
//  HomeViewModel.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import Foundation
import Photos

@MainActor
final class HomeViewModel {

    struct OutputItem: Hashable, Sendable {
        let id: String         // stable for Diffable
        let title: String      // e.g., "A", "B", ..., "OTHERS"
        let count: Int
        let groupRaw: String?  // "a"..."t" or nil (Others)
    }

    // Services
    private let library: PhotoLibraryService
    private let scanner: ScannerService
    private let persistence: PersistenceService

    // Data
    private var assets: [PHAsset] = []
    private(set) var groupedIDs: [PhotoGroup: [String]] = [:]
    private(set) var othersIDs: [String] = []

    // Progress
    private(set) var processed: Int = 0
    private(set) var total: Int = 0

    // Outputs
    var onItemsChanged: (([OutputItem]) -> Void)?
    var onProgressChanged: ((Double, String) -> Void)?
    var onFinished: (() -> Void)?

    init(library: PhotoLibraryService, scanner: ScannerService, persistence: PersistenceService = PersistenceService()) {
        self.library = library
        self.scanner = scanner
        self.persistence = persistence
        
        // Listen for app lifecycle events
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: .appDidEnterBackground,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc private func appDidEnterBackground() {
        // Save state when app goes to background
        saveState()
    }

    func start() {
        library.requestAuthorization { [weak self] status in
            guard let self else { return }
            guard status == .authorized || status == .limited else { return }

            self.assets = self.library.fetchAllImageAssets()
            self.total = self.assets.count
            
            // Try to load saved state
            if let savedState = self.persistence.load() {
                // Check if the saved state is still valid (same total count)
                if savedState.total == self.total {
                    self.processed = savedState.processed
                    self.groupedIDs = savedState.grouped
                    self.othersIDs = savedState.others
                    self.emitSnapshot()
                    self.emitProgress()
                    
                    // Resume scanning from where we left off
                    Task {
                        for await event in await self.scanner.scan(assets: self.assets, startIndex: savedState.lastProcessedIndex, maxConcurrent: 6) {
                            await MainActor.run {
                                // Only process if we haven't exceeded the total
                                if self.processed < self.total {
                                    self.processed += 1
                                    if let g = event.group {
                                        self.groupedIDs.add(event.id, to: g)
                                    } else {
                                        self.othersIDs.append(event.id)
                                    }
                                    if self.processed % 5 == 0 || self.processed == self.total {
                                        self.emitSnapshot()
                                        self.emitProgress()
                                        self.saveState()
                                    }
                                }
                            }
                        }
                        await MainActor.run {
                            self.emitSnapshot()
                            self.emitProgress()
                            self.persistence.clear() // Clear saved state when complete
                            self.onFinished?()
                        }
                    }
                    return
                }
            }
            
            // Start fresh scan
            self.processed = 0
            self.groupedIDs = [:]
            self.othersIDs = []
            self.emitProgress()

            Task {
                for await event in await self.scanner.scan(assets: self.assets, startIndex: 0, maxConcurrent: 6) {
                    await MainActor.run {
                        // Only process if we haven't exceeded the total
                        if self.processed < self.total {
                            self.processed += 1
                            if let g = event.group {
                                self.groupedIDs.add(event.id, to: g)
                            } else {
                                self.othersIDs.append(event.id)
                            }
                            if self.processed % 5 == 0 || self.processed == self.total {
                                self.emitSnapshot()
                                self.emitProgress()
                                self.saveState()
                            }
                        }
                    }
                }
                await MainActor.run {
                    self.emitSnapshot()
                    self.emitProgress()
                    self.persistence.clear() // Clear saved state when complete
                    self.onFinished?()
                }
            }
        }
    }

    func cancel() {
        Task { await scanner.cancel() }
    }

    private func emitProgress() {
        let pct = total == 0 ? 0 : min(1.0, Double(processed) / Double(total))
        let label = "Scanning photos: \(Int(pct * 100))% (\(processed)/\(total))"
        onProgressChanged?(pct, label)
    }

    private func emitSnapshot() {
        var items: [OutputItem] = []

        let nonEmpty = groupedIDs
            .filter { !$0.value.isEmpty }
            .sorted { $0.key.rawValue < $1.key.rawValue }

        for (g, ids) in nonEmpty {
            items.append(OutputItem(
                id: "g-\(g.rawValue)",
                title: g.rawValue.uppercased(),
                count: ids.count,
                groupRaw: g.rawValue
            ))
        }

        if !othersIDs.isEmpty {
            items.append(OutputItem(
                id: "others",
                title: "OTHERS",
                count: othersIDs.count,
                groupRaw: nil
            ))
        }

        onItemsChanged?(items)
    }
    // MARK: - Selection helper
    func dataForGroupRaw(_ groupRaw: String?) -> (title: String, ids: [String]) {
        if let raw = groupRaw, let g = PhotoGroup(rawValue: raw) {
            return (title: g.rawValue.uppercased(), ids: groupedIDs[g] ?? [])
        } else {
            return (title: "OTHERS", ids: othersIDs)
        }
    }
    
    // MARK: - Persistence
    private func saveState() {
        let state = PersistedState(
            lastProcessedIndex: processed,
            grouped: groupedIDs,
            others: othersIDs,
            processed: processed,
            total: total
        )
        persistence.save(state)
    }

}

