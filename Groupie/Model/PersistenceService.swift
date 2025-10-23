//
//  PersistenceService.swift
//  Groupie
//
//  Created by boran barut on 19.10.2025.
//

import Foundation

// Stores and restores scan progress to disk as JSON
final class PersistenceService {
    private let fm = FileManager.default
    private let dir: URL
    private let file: URL

    init(filename: String = "scan-state.json") {
        let appSup = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        dir = appSup.appendingPathComponent(Bundle.main.bundleIdentifier ?? "App", isDirectory: true)
        file = dir.appendingPathComponent(filename)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
    }

    func load() -> PersistedState? {
        guard fm.fileExists(atPath: file.path) else { return nil }
        do {
            let data = try Data(contentsOf: file)
            return try JSONDecoder().decode(PersistedState.self, from: data)
        } catch {
            print("📂 Persistence load error:", error)
            return nil
        }
    }

    func save(_ state: PersistedState) {
        do {
            let data = try JSONEncoder().encode(state)
            try data.write(to: file, options: .atomic)
            print("💾 Saved progress to:", file.lastPathComponent)
        } catch {
            print("❌ Persistence save error:", error)
        }
    }

    func clear() {
        try? fm.removeItem(at: file)
    }
}
