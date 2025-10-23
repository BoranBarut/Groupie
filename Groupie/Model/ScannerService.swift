//
//  ScannerService.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import Foundation
import Photos

struct ScanEvent {
    let index: Int
    let id: String
    let group: PhotoGroup?   // nil => Others
}

/// Actor keeps state safe; avoids MainActor violations by hopping where required.
actor ScannerService {
    private var cancelFlag = false
    func cancel() { cancelFlag = true }
    private func isCancelled() -> Bool { cancelFlag }

    /// Scans assets concurrently, yielding events as each finishes (completion order).
    func scan(assets: [PHAsset], startIndex: Int = 0, maxConcurrent: Int = 6) -> AsyncStream<ScanEvent> {
        precondition(maxConcurrent > 0, "maxConcurrent must be > 0")
        let clampedStart = max(0, min(startIndex, assets.count))

        return AsyncStream { continuation in
            Task.detached(priority: .userInitiated) { [weak self] in
                guard let self else { continuation.finish(); return }

                await withTaskGroup(of: ScanEvent?.self) { group in
                    var inFlight = 0

                    func enqueue(_ index: Int, _ asset: PHAsset) {
                        group.addTask {
                            // Use MainActor for PHAsset + helper methods (modern SDKs isolate them)
                            let id: String = await MainActor.run { asset.localIdentifier }
                            let hash: Double = await MainActor.run { asset.reliableHash() }
                            let grp: PhotoGroup? = await MainActor.run { PhotoGroup.group(for: hash) }
                            return ScanEvent(index: index, id: id, group: grp)
                        }
                    }

                    for (idx, asset) in assets.enumerated().dropFirst(clampedStart) {
                        if await self.isCancelled() { break }
                        if inFlight >= maxConcurrent {
                            if let ev = await group.next() {
                                if let ev = ev { continuation.yield(ev) }
                                inFlight -= 1
                            }
                        }
                        enqueue(idx, asset)
                        inFlight += 1
                    }

                    while let ev = await group.next() {
                        if let ev = ev { continuation.yield(ev) }
                    }
                }

                continuation.finish()
            }
        }
    }
}
