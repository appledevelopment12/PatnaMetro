//
//  PlaceRepository.swift
//  Patna Metro
//
//  Explore Patna places: server (/api/places) > disk cache > bundled PlacesData.
//  Also finds the nearest metro station for each place.
//

import Foundation
import CoreLocation

extension Notification.Name {
    static let placesDidUpdate = Notification.Name("PatnaMetro.placesDidUpdate")
}

@MainActor
final class PlaceRepository {

    static let shared = PlaceRepository()

    private(set) var places: [Place] = PlacesData.places
    private let cacheURL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("places_cache.json")
    private let favoritesKey = "PatnaMetro.favoritePlaces"
    private var isRefreshing = false

    init() {
        if let data = try? Data(contentsOf: cacheURL),
           let cached = try? JSONDecoder().decode([Place].self, from: data), !cached.isEmpty {
            places = cached
        }
    }

    // MARK: Queries

    func place(id: String) -> Place? { places.first { $0.id == id } }

    func places(in category: PlaceCategory) -> [Place] { places.filter { $0.category == category } }

    func search(_ query: String, in category: PlaceCategory?) -> [Place] {
        let q = SearchNormalizer.normalize(query)
        let base = category.map { places(in: $0) } ?? places
        guard !q.isEmpty else { return base }
        return base.filter { place in
            [place.name, place.hi, place.kind, place.kindHi].contains { SearchNormalizer.normalize($0).contains(q) }
        }
    }

    /// Nearest metro station (any status) to a place.
    func nearestStation(to place: Place) -> NearestStationInfo? {
        guard let location = place.location,
              let nearest = StationRepository.shared.nearestStation(to: location) else { return nil }
        return NearestStationInfo(station: nearest.station, meters: nearest.distance)
    }

    /// Places whose nearest station is this one (within ~1.5 km), for "Nearby:" tags on line pages.
    func attractions(near station: MetroStation, maxMeters: CLLocationDistance = 1500) -> [Place] {
        places.filter { $0.category == .tourist }.filter { place in
            guard let info = nearestStation(to: place) else { return false }
            return info.station.id == station.id && info.meters <= maxMeters
        }
    }

    /// Other places close to this one.
    func nearby(_ place: Place, limit: Int = 4) -> [Place] {
        guard let location = place.location else { return Array(places(in: place.category).filter { $0.id != place.id }.prefix(limit)) }
        return places
            .filter { $0.id != place.id && $0.category != .parking && $0.location != nil }
            .sorted { ($0.location!.distance(from: location)) < ($1.location!.distance(from: location)) }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: Favourites

    func isFavorite(_ place: Place) -> Bool {
        (UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []).contains(place.id)
    }

    func toggleFavorite(_ place: Place) {
        var ids = UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []
        if let index = ids.firstIndex(of: place.id) { ids.remove(at: index) } else { ids.append(place.id) }
        UserDefaults.standard.set(ids, forKey: favoritesKey)
    }

    // MARK: Refresh from API

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let fresh = try await APIClient.shared.fetchPlaces()
            guard !fresh.isEmpty else { return }
            places = fresh
            if let data = try? JSONEncoder().encode(fresh) { try? data.write(to: cacheURL, options: .atomic) }
            NotificationCenter.default.post(name: .placesDidUpdate, object: nil)
        } catch {
            #if DEBUG
            print("[PlaceRepository] refresh failed:", error.localizedDescription)
            #endif
        }
    }
}
