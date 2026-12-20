//
//  RouteFinder.swift
//  Patna Metro
//
//  Offline route planner. Works without internet and returns up to 3 options
//  (fastest first), with legs, interchanges, direction ("towards ..."), time and fare.
//
//  How it works:
//   1. Build a graph: two stations are connected if they are next to each other on a line.
//   2. Find all simple paths between origin and destination (network is small: ~25 stations).
//   3. For every path choose lines that need the FEWEST interchanges.
//   4. Estimate time = running time from distance + dwell time + interchange penalty.
//   5. Sort by time, drop options that are much slower than the best one.
//

import Foundation
import CoreLocation

struct RouteFinder {

    struct Settings {
        var averageSpeedKmh: Double = 32        // average running speed between stations
        var dwellMinutesPerStop: Double = 0.5   // time standing at each station
        var minimumMinutesPerHop: Double = 1.5
        var interchangeMinutes: Double = 5      // walking between platforms + waiting
        var maxResults = 3
        var maxPathsToExplore = 500             // safety limit for bigger future networks
    }

    enum RouteError: LocalizedError {
        case sameStation
        case unknownStation(String)
        case noRoute

        var errorDescription: String? {
            switch self {
            case .sameStation:              return L.s("error.sameStation")
            case .unknownStation(let name): return "\"\(name)\" is not a Patna Metro station."
            case .noRoute:                  return L.s("error.noRoute")
            }
        }
    }

    private struct Edge {
        let to: String
        let lineId: String
    }

    let settings: Settings
    private let stationById: [String: MetroStation]
    private let lineById: [String: MetroLine]
    private let adjacency: [String: [Edge]]

    init(lines: [MetroLine], stations: [MetroStation], settings: Settings = Settings()) {
        // Build in local variables first, then assign to self
        // (a closure can't use self before every property is set).
        let stationIndex = Dictionary(uniqueKeysWithValues: stations.map { ($0.id, $0) })
        let lineIndex = Dictionary(uniqueKeysWithValues: lines.map { ($0.id, $0) })

        var graph: [String: [Edge]] = [:]
        for line in lines {
            let ids = line.stationIds.filter { stationIndex[$0] != nil }
            for (a, b) in zip(ids, ids.dropFirst()) {
                graph[a, default: []].append(Edge(to: b, lineId: line.id))
                graph[b, default: []].append(Edge(to: a, lineId: line.id))
            }
        }

        self.settings = settings
        self.stationById = stationIndex
        self.lineById = lineIndex
        self.adjacency = graph
    }

    @MainActor
    init(repository: StationRepository = .shared, settings: Settings = Settings()) {
        self.init(lines: repository.lines, stations: repository.stations, settings: settings)
    }

    // MARK: - Public

    func journeys(from originId: String, to destinationId: String) throws -> [Journey] {
        guard originId != destinationId else { throw RouteError.sameStation }
        guard stationById[originId] != nil else { throw RouteError.unknownStation(originId) }
        guard stationById[destinationId] != nil else { throw RouteError.unknownStation(destinationId) }

        let paths = simplePaths(from: originId, to: destinationId)
        var journeys = paths.compactMap(buildJourney)
        guard !journeys.isEmpty else { throw RouteError.noRoute }

        journeys.sort {
            if $0.minutes != $1.minutes { return $0.minutes < $1.minutes }
            return $0.interchanges < $1.interchanges
        }

        // Keep alternatives that are still reasonable.
        let best = journeys[0].minutes
        let limit = best * 2 + 10
        return Array(journeys.filter { $0.minutes <= limit }.prefix(settings.maxResults))
    }

    /// Fastest journey only.
    func bestJourney(from originId: String, to destinationId: String) throws -> Journey {
        try journeys(from: originId, to: destinationId)[0]
    }

    // MARK: - Path search (DFS, simple paths only)

    private func simplePaths(from start: String, to goal: String) -> [[String]] {
        var results: [[String]] = []
        var path = [start]
        var visited: Set<String> = [start]
        var explored = 0

        func dfs(_ current: String) {
            guard explored < settings.maxPathsToExplore else { return }
            if current == goal {
                results.append(path)
                explored += 1
                return
            }
            // Unique neighbours (two lines could share the same track segment).
            var seen: Set<String> = []
            for edge in adjacency[current] ?? [] {
                if visited.contains(edge.to) || seen.contains(edge.to) { continue }
                seen.insert(edge.to)
                visited.insert(edge.to)
                path.append(edge.to)
                dfs(edge.to)
                path.removeLast()
                visited.remove(edge.to)
            }
        }

        dfs(start)
        return results
    }

    // MARK: - Line assignment (fewest interchanges)

    /// For each hop pick a line so the number of line changes is minimal.
    private func assignLines(to path: [String]) -> [String]? {
        let hopLines: [[String]] = zip(path, path.dropFirst()).map { a, b in
            Array(Set((adjacency[a] ?? []).filter { $0.to == b }.map(\.lineId))).sorted()
        }
        guard !hopLines.isEmpty, !hopLines.contains(where: \.isEmpty) else { return nil }

        // dp[i][line] = (changes, previous line)
        var dp: [[String: (changes: Int, prev: String?)]] = Array(repeating: [:], count: hopLines.count)
        for line in hopLines[0] { dp[0][line] = (changes: 0, prev: nil) }

        for i in 1..<hopLines.count {
            for line in hopLines[i] {
                var best: (changes: Int, prev: String?)? = nil
                for (prevLine, value) in dp[i - 1] {
                    let cost = value.changes + (prevLine == line ? 0 : 1)
                    if let current = best, cost > current.changes || (cost == current.changes && prevLine != line) {
                        continue
                    }
                    best = (changes: cost, prev: prevLine)
                }
                if let best { dp[i][line] = best }
            }
        }

        guard var current = dp[hopLines.count - 1].min(by: { $0.value.changes < $1.value.changes })?.key else {
            return nil
        }
        var result = [current]
        var i = hopLines.count - 1
        while i > 0, let prev = dp[i][current]?.prev {
            result.append(prev)
            current = prev
            i -= 1
        }
        return result.reversed()
    }

    // MARK: - Build journey

    private func hopMinutes(_ a: MetroStation, _ b: MetroStation) -> (minutes: Double, km: Double) {
        let km = a.location.distance(from: b.location) / 1000
        let running = km / settings.averageSpeedKmh * 60
        return (max(running + settings.dwellMinutesPerStop, settings.minimumMinutesPerHop), km)
    }

    private func buildJourney(path: [String]) -> Journey? {
        guard path.count >= 2, let hopLineIds = assignLines(to: path) else { return nil }
        let stations = path.compactMap { stationById[$0] }
        guard stations.count == path.count else { return nil }

        var legs: [JourneyLeg] = []
        var totalKm = 0.0
        var totalMinutes = 0.0

        var legStart = 0
        for hop in 0..<hopLineIds.count {
            let isLastHop = hop == hopLineIds.count - 1
            let lineChangesNext = !isLastHop && hopLineIds[hop + 1] != hopLineIds[hop]
            guard isLastHop || lineChangesNext else { continue }

            // Leg covers hops legStart...hop  ->  stations legStart...hop+1
            let lineId = hopLineIds[hop]
            guard let line = lineById[lineId] else { return nil }
            let legStations = Array(stations[legStart...(hop + 1)])

            var legMinutes = 0.0
            for (a, b) in zip(legStations, legStations.dropFirst()) {
                let h = hopMinutes(a, b)
                legMinutes += h.minutes
                totalKm += h.km
            }

            let towards = terminal(of: line, from: legStations.first!.id, to: legStations.last!.id)
            legs.append(JourneyLeg(line: line, stations: legStations, towards: towards, minutes: legMinutes))
            totalMinutes += legMinutes
            legStart = hop + 1
        }

        totalMinutes += Double(max(legs.count - 1, 0)) * settings.interchangeMinutes
        let stops = path.count - 1

        return Journey(legs: legs,
                       distanceKm: (totalKm * 10).rounded() / 10,
                       minutes: Int(totalMinutes.rounded(.up)),
                       fare: FareCalculator.fare(forStops: stops))
    }

    /// Terminal station in the direction of travel.
    private func terminal(of line: MetroLine, from: String, to: String) -> MetroStation {
        let ids = line.stationIds
        let i = ids.firstIndex(of: from) ?? 0
        let j = ids.firstIndex(of: to) ?? 0
        let terminalId = (j >= i ? ids.last : ids.first) ?? to
        return stationById[terminalId] ?? stationById[to]!
    }
}
