//
//  MetroModel.swift
//  Patna Metro
//
//  Core models used across the app.
//  These are UIKit-free so they can be unit tested easily.
//

import Foundation
import CoreLocation

// MARK: - Station status

enum StationStatus: String, Codable, CaseIterable {
    case operational
    case underConstruction = "under_construction"
    case closed
    case unknown

    /// Unknown values from the server should never crash decoding.
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = StationStatus(rawValue: raw.lowercased()) ?? .unknown
    }

    var displayText: String {
        switch self {
        case .operational:       return "Operational"
        case .underConstruction: return "Coming soon"
        case .closed:            return "Closed"
        case .unknown:           return "Status unknown"
        }
    }

    var isOpen: Bool { self == .operational }
}

// MARK: - Line

struct MetroLine: Codable, Hashable {
    let id: String            // "blue", "red"
    let name: String          // "Blue Line"
    let hindiName: String
    let colorHex: String
    /// Station ids in running order, terminal to terminal.
    let stationIds: [String]

    var firstStationId: String? { stationIds.first }
    var lastStationId: String? { stationIds.last }
}

// MARK: - Station

struct MetroStation: Codable, Hashable {
    let id: String
    var name: String
    var hindiName: String
    var lineIds: [String]
    var status: StationStatus
    var latitude: Double
    var longitude: Double
    /// Other spellings people type: "ISBT", "Patna Station", "Aakashwani"...
    var aliases: [String] = []

    var isInterchange: Bool { lineIds.count > 1 }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    /// "New ISBT · न्यू आईएसबीटी"
    var displayName: String {
        hindiName.isEmpty ? name : "\(name) · \(hindiName)"
    }

    /// Text used for search matching.
    var searchKeys: [String] {
        ([name, hindiName, id] + aliases).map(SearchNormalizer.normalize)
    }
}

// MARK: - Server DTO  (GET /api/stations)

/// Matches your backend:
/// {"id":"new_isbt","name":"New ISBT","hi":"न्यू आईएसबीटी","lines":["blue"],
///  "status":"operational","lineNames":["Blue Line"]}
/// lat / lng / aliases are optional: if you add them to the backend later they will be used.
struct StationDTO: Codable {
    let id: String
    let name: String
    let hi: String?
    let lines: [String]
    let status: StationStatus
    let lineNames: [String]?
    let lat: Double?
    let lng: Double?
    let aliases: [String]?
}

// MARK: - Journey (result of route finding)

struct Fare: Hashable {
    let amount: Int
    /// true when the fare is not an officially published value.
    let isEstimated: Bool

    var displayText: String { isEstimated ? "₹\(amount) \(L.s("common.estShort"))" : "₹\(amount)" }
}

struct JourneyLeg: Hashable {
    let line: MetroLine
    /// Stations on this leg, including the boarding and alighting station.
    let stations: [MetroStation]
    /// Terminal station in the direction of travel ("towards ...").
    let towards: MetroStation
    let minutes: Double

    var from: MetroStation { stations.first! }
    var to: MetroStation { stations.last! }
    var stops: Int { max(stations.count - 1, 0) }
}

struct Journey: Hashable {
    let legs: [JourneyLeg]
    let distanceKm: Double
    let minutes: Int
    let fare: Fare

    var origin: MetroStation { legs.first!.from }
    var destination: MetroStation { legs.last!.to }
    var interchanges: Int { max(legs.count - 1, 0) }
    var totalStops: Int { legs.reduce(0) { $0 + $1.stops } }

    /// Every station in travel order (interchange station listed once).
    var allStations: [MetroStation] {
        var result: [MetroStation] = []
        for leg in legs {
            for station in leg.stations where result.last?.id != station.id {
                result.append(station)
            }
        }
        return result
    }

    /// Stations on the journey that are not open yet.
    var nonOperationalStations: [MetroStation] {
        allStations.filter { !$0.status.isOpen }
    }

    var isFullyOperational: Bool { nonOperationalStations.isEmpty }

    var summary: String {
        let changes = interchanges == 0 ? "Direct" : "\(interchanges) change\(interchanges > 1 ? "s" : "")"
        return "\(minutes) min · \(totalStops) stop\(totalStops == 1 ? "" : "s") · \(changes) · \(fare.displayText)"
    }
}

// MARK: - Search helper

enum SearchNormalizer {
    /// Lowercase, strip accents, hyphens, dots and spaces so
    /// "Moin-ul-Haq", "moin ul haq" and "MoinUlHaq" all match.
    static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined()
    }
}

// MARK: - Legacy server route response
// Kept so old code / the Firebase getRoute function still decode if you need them.

struct MetroRouteResponse: Codable {
    let start: String
    let end: String
    let routes: [Route]
    let totalRoutes: Int
}

struct Route: Codable {
    let route: [Station]
    let totalStops: Int
    let estimatedTime: Int
    let fare: Int
    let totalLineChanges: Int
}

struct Station: Codable {
    let stationName: String
    let lineName: String
    let isInterchange: Bool
    let changeHere: Bool
    let marker: Bool
}
