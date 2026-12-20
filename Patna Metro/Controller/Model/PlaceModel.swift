//
//  PlaceModel.swift
//  Patna Metro
//
//  "Explore Patna" places: tourist spots, food, shopping, parking.
//  Same JSON shape as the API's /api/places, so server data can replace the bundled list.
//

import Foundation
import CoreLocation

enum PlaceCategory: String, Codable, CaseIterable {
    case tourist, food, shopping, parking

    var titleKey: String { "explore.cat.\(rawValue)" }
    var symbol: String {
        switch self {
        case .tourist:  return "building.columns"
        case .food:     return "fork.knife"
        case .shopping: return "bag"
        case .parking:  return "parkingsign"
        }
    }
}

struct Place: Codable, Hashable, Identifiable {
    let id: String
    let category: PlaceCategory
    let name: String
    let hi: String
    let kind: String
    let kindHi: String
    let about: String
    let aboutHi: String
    let timings: String?
    let timingsHi: String?
    let entry: String?
    let bestTime: String?
    let bestTimeHi: String?
    let duration: String?
    let durationHi: String?
    /// nil = not one fixed spot (e.g. "Litti Chokha" is sold everywhere); `searchQuery` is used for Maps.
    let lat: Double?
    let lng: Double?
    let searchQuery: String?
    /// Name of the picture in Assets.xcassets.
    let image: String
    /// Optional photo from the server; shown instead of `image` once downloaded.
    let imageURL: String?

    var coordinate: CLLocationCoordinate2D? {
        guard let lat, let lng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    var location: CLLocation? {
        guard let lat, let lng else { return nil }
        return CLLocation(latitude: lat, longitude: lng)
    }

    var remoteImageURL: URL? {
        guard let imageURL, !imageURL.isEmpty else { return nil }
        if imageURL.hasPrefix("http") { return URL(string: imageURL) }
        return AppConfig.baseURL.appendingPathComponent(imageURL)
    }

    // Localised text
    var localizedName: String { LanguageManager.shared.isHindi ? hi : name }
    var secondaryName: String { AppPreferences.bilingualNames ? (LanguageManager.shared.isHindi ? name : hi) : "" }
    var localizedKind: String { LanguageManager.shared.isHindi ? kindHi : kind }
    var localizedAbout: String { LanguageManager.shared.isHindi ? aboutHi : about }
    var localizedTimings: String? { LanguageManager.shared.isHindi ? (timingsHi ?? timings) : timings }
    var localizedBestTime: String? { LanguageManager.shared.isHindi ? (bestTimeHi ?? bestTime) : bestTime }
    var localizedDuration: String? { LanguageManager.shared.isHindi ? (durationHi ?? duration) : duration }
}

/// Nearest metro station to a place, with walking estimate.
struct NearestStationInfo {
    let station: MetroStation
    let meters: CLLocationDistance

    /// ~5 km/h walking, plus a little for crossings.
    var walkMinutes: Int { max(1, Int((meters / 1000 / 5 * 60).rounded(.up)) + 1) }
    var distanceText: String { DistanceFormatter.text(meters: meters) }
}
