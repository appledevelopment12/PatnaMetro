//
//  StationRepository.swift
//  Patna Metro
//
//  Single source of truth for stations and lines.
//  Order of preference:  server (live)  >  disk cache  >  bundled data.
//

import Foundation
import CoreLocation

extension Notification.Name {
    static let stationsDidUpdate = Notification.Name("PatnaMetro.stationsDidUpdate")
}

@MainActor
final class StationRepository {

    static let shared = StationRepository()

    enum DataSource: Equatable {
        case bundled
        case cache(Date)
        case server(Date)

        var displayText: String {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: LanguageManager.shared.isHindi ? "hi_IN" : "en_IN")
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            switch self {
            case .bundled:         return L.s("data.bundled")
            case .cache(let date): return L.f("data.cache", formatter.string(from: date))
            case .server(let date):return L.f("data.live", formatter.string(from: date))
            }
        }
    }

    private(set) var lines: [MetroLine] = MetroNetworkData.lines
    private(set) var stations: [MetroStation] = MetroNetworkData.stations
    private(set) var source: DataSource = .bundled
    private(set) var lastError: Error?

    private var stationById: [String: MetroStation] = [:]
    private var refreshTask: Task<Void, Never>?

    private let api: APIClient
    private let cacheURL: URL = FileManager.default
        .urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("stations_cache.json")

    init(api: APIClient = .shared) {
        self.api = api
        rebuildIndex()
        loadCache()
    }

    // MARK: - Lookups

    func station(id: String) -> MetroStation? { stationById[id] }

    func line(id: String) -> MetroLine? { lines.first { $0.id == id } }

    func stations(onLine lineId: String) -> [MetroStation] {
        line(id: lineId)?.stationIds.compactMap { stationById[$0] } ?? []
    }

    /// Stations sorted alphabetically (for pickers).
    var sortedStations: [MetroStation] {
        stations.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Search by English name, Hindi name, id or alias. Best matches first.
    func search(_ query: String) -> [MetroStation] {
        let q = SearchNormalizer.normalize(query)
        guard !q.isEmpty else { return sortedStations }

        func score(_ station: MetroStation) -> Int? {
            let keys = station.searchKeys
            if keys.contains(q) { return 0 }                       // exact
            if keys.contains(where: { $0.hasPrefix(q) }) { return 1 } // prefix
            if keys.contains(where: { $0.contains(q) }) { return 2 }  // contains
            return nil
        }

        return stations
            .compactMap { station in score(station).map { (station, $0) } }
            .sorted { $0.1 != $1.1 ? $0.1 < $1.1 : $0.0.name < $1.0.name }
            .map { $0.0 }
    }

    /// Resolve free text typed by the user to exactly one station (exact match only).
    func resolve(_ text: String) -> MetroStation? {
        let q = SearchNormalizer.normalize(text)
        guard !q.isEmpty else { return nil }
        // Field text may be "Name · हिंदी" from the dropdown.
        if let exact = stations.first(where: { SearchNormalizer.normalize($0.displayName) == q }) {
            return exact
        }
        return stations.first { $0.searchKeys.contains(q) }
    }

    /// Nearest station to a location, with distance in metres.
    func nearestStation(to location: CLLocation) -> (station: MetroStation, distance: CLLocationDistance)? {
        stations
            .map { (station: $0, distance: $0.location.distance(from: location)) }
            .min { $0.distance < $1.distance }
    }

    // MARK: - Refresh

    /// Fetch latest stations from the server. Safe to call many times; only one request runs.
    func refresh() async {
        if let refreshTask {
            await refreshTask.value
            return
        }
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let dtos = try await self.api.fetchStations()
                self.apply(dtos)
                self.source = .server(Date())
                self.lastError = nil
                self.saveCache(dtos)
            } catch {
                self.lastError = error
                #if DEBUG
                print("[StationRepository] refresh failed:", error.localizedDescription)
                #endif
            }
            NotificationCenter.default.post(name: .stationsDidUpdate, object: nil)
        }
        refreshTask = task
        await task.value
        refreshTask = nil
    }

    // MARK: - Merge

    /// Server values override bundled values for stations with the same id.
    /// Coordinates & line order stay from bundled data unless the server sends lat/lng.
    private func apply(_ dtos: [StationDTO]) {
        var merged = Dictionary(uniqueKeysWithValues: MetroNetworkData.stations.map { ($0.id, $0) })

        for dto in dtos {
            if var existing = merged[dto.id] {
                existing.name = dto.name
                if let hi = dto.hi, !hi.isEmpty { existing.hindiName = hi }
                if !dto.lines.isEmpty { existing.lineIds = dto.lines }
                existing.status = dto.status
                if let lat = dto.lat, let lng = dto.lng {
                    existing.latitude = lat
                    existing.longitude = lng
                }
                if let aliases = dto.aliases {
                    existing.aliases = Array(Set(existing.aliases + aliases))
                }
                merged[dto.id] = existing
            } else if let lat = dto.lat, let lng = dto.lng {
                // New station from server that the app doesn't know yet.
                // It can be shown in lists/map; routing needs it in a line's stationIds.
                merged[dto.id] = MetroStation(id: dto.id, name: dto.name, hindiName: dto.hi ?? "",
                                              lineIds: dto.lines, status: dto.status,
                                              latitude: lat, longitude: lng,
                                              aliases: dto.aliases ?? [])
            }
        }

        // Keep the bundled order, then any new ones.
        let bundledOrder = MetroNetworkData.stations.map(\.id)
        let extra = merged.keys.filter { !bundledOrder.contains($0) }.sorted()
        stations = (bundledOrder + extra).compactMap { merged[$0] }
        rebuildIndex()
    }

    private func rebuildIndex() {
        stationById = Dictionary(uniqueKeysWithValues: stations.map { ($0.id, $0) })
    }

    // MARK: - Disk cache

    private struct CacheFile: Codable {
        let savedAt: Date
        let stations: [StationDTO]
    }

    private func saveCache(_ dtos: [StationDTO]) {
        do {
            let data = try JSONEncoder().encode(CacheFile(savedAt: Date(), stations: dtos))
            try data.write(to: cacheURL, options: .atomic)
        } catch {
            #if DEBUG
            print("[StationRepository] cache write failed:", error)
            #endif
        }
    }

    private func loadCache() {
        guard let data = try? Data(contentsOf: cacheURL),
              let cache = try? JSONDecoder().decode(CacheFile.self, from: data) else { return }
        apply(cache.stations)
        source = .cache(cache.savedAt)
    }
}
