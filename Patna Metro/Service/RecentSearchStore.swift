//
//  RecentSearchStore.swift
//  Patna Metro
//
//  Remembers the last few searched routes (saved in UserDefaults).
//

import Foundation

struct RecentSearch: Codable, Hashable {
    let fromId: String
    let toId: String
}

final class RecentSearchStore {

    static let shared = RecentSearchStore()

    private let key = "PatnaMetro.recentSearches"
    private let maxItems = 8
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var all: [RecentSearch] {
        guard let data = defaults.data(forKey: key),
              let items = try? JSONDecoder().decode([RecentSearch].self, from: data) else { return [] }
        return items
    }

    func add(fromId: String, toId: String) {
        let item = RecentSearch(fromId: fromId, toId: toId)
        var items = all.filter { $0 != item }
        items.insert(item, at: 0)
        save(Array(items.prefix(maxItems)))
    }

    func remove(_ item: RecentSearch) {
        save(all.filter { $0 != item })
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }

    private func save(_ items: [RecentSearch]) {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: key)
        }
    }
}
