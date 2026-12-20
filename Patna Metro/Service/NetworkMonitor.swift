//
//  NetworkMonitor.swift
//  Patna Metro
//
//  Watches connectivity. When the device comes back online the station
//  list is refreshed automatically.
//

import Foundation
import Network

extension Notification.Name {
    static let networkStatusChanged = Notification.Name("PatnaMetro.networkStatusChanged")
}

final class NetworkMonitor {

    static let shared = NetworkMonitor()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "PatnaMetro.NetworkMonitor")
    private(set) var isConnected = true

    private init() {}

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let connected = path.status == .satisfied
            guard connected != self.isConnected else { return }
            self.isConnected = connected
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .networkStatusChanged, object: connected)
            }
        }
        monitor.start(queue: queue)
    }

    func stop() {
        monitor.cancel()
    }
}
