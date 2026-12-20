//
//  APIClient.swift
//  Patna Metro
//
//  Small async/await networking layer with typed errors.
//

import Foundation

// MARK: - Config

enum AppConfig {
    /// Public API on Vercel (works on simulator and real iPhone).
    /// For local testing you can temporarily use "http://localhost:3000" (simulator only).
    static let baseURL = URL(string: "https://patna-metro-api.vercel.app")!

    static let requestTimeout: TimeInterval = 15
}

// MARK: - Errors

enum APIError: LocalizedError {
    case offline
    case invalidResponse
    case server(statusCode: Int)
    case decoding(Error)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .offline:              return "You are offline. Showing saved station data."
        case .invalidResponse:      return "The server sent an invalid response."
        case .server(let code):     return "Server error (\(code)). Please try again."
        case .decoding:             return "Could not read data from the server."
        case .transport(let error): return error.localizedDescription
        }
    }
}

// MARK: - Endpoints

enum Endpoint {
    case stations
    case places

    var path: String {
        switch self {
        case .stations: return "/api/stations"
        case .places:   return "/api/places"
        }
    }

    var method: String { "GET" }
}

// MARK: - Client

final class APIClient: @unchecked Sendable {

    static let shared = APIClient()

    private let session: URLSession
    private let decoder = JSONDecoder()

    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = AppConfig.requestTimeout
            config.waitsForConnectivity = false
            self.session = URLSession(configuration: config)
        }
    }

    func request<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        var request = URLRequest(url: AppConfig.baseURL.appendingPathComponent(endpoint.path))
        request.httpMethod = endpoint.method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet
                                        || error.code == .networkConnectionLost {
            throw APIError.offline
        } catch {
            throw APIError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw APIError.server(statusCode: http.statusCode) }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error)
        }
    }

    // MARK: Convenience

    func fetchStations() async throws -> [StationDTO] {
        try await request(.stations, as: [StationDTO].self)
    }

    func fetchPlaces() async throws -> [Place] {
        try await request(.places, as: [Place].self)
    }
}
