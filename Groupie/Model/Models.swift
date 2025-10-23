//
//  Models.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import Foundation

// Holds per-group asset IDs
typealias GroupedResults = [PhotoGroup: [String]]

struct ScanProgress: Codable {
    var processed: Int
    var total: Int
    var percentage: Double { total == 0 ? 0 : (Double(processed) / Double(total)) }
}

struct PersistedState: Codable {
    var lastProcessedIndex: Int
    var grouped: GroupedResults
    var others: [String]
    var processed: Int
    var total: Int
}

extension Dictionary where Key == PhotoGroup, Value == [String] {
    mutating func add(_ id: String, to group: PhotoGroup) {
        var arr = self[group, default: []]
        arr.append(id)
        self[group] = arr
    }
}
