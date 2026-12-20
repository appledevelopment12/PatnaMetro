//
//  AppHelpers.swift
//  Patna Metro
//
//  Small shared helpers: colours, alerts, service-hours text, distance text.
//

import UIKit

// MARK: - Colours

extension UIColor {
    convenience init(hex: String) {
        var value: UInt64 = 0
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255,
                  green: CGFloat((value >> 8) & 0xFF) / 255,
                  blue: CGFloat(value & 0xFF) / 255,
                  alpha: 1)
    }
}

extension MetroLine {
    var color: UIColor { UIColor(hex: colorHex) }
}

// MARK: - Alerts

extension UIViewController {
    func showAlert(title: String? = nil, message: String) {
        let alert = UIAlertController(title: title ?? L.s("app.name"), message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: L.s("common.ok"), style: .default))
        present(alert, animated: true)
    }

    func showError(_ error: Error) {
        showAlert(title: L.s("common.error"), message: error.localizedDescription)
    }
}

// MARK: - Service hours

enum MetroServiceStatus {
    static func isRunning(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= MetroNetworkData.Service.openingHour && hour < MetroNetworkData.Service.closingHour
    }

    static var hoursText: String {
        String(format: "%02d:00 – %02d:00",
               MetroNetworkData.Service.openingHour, MetroNetworkData.Service.closingHour)
    }

    static func localizedStatusText(at date: Date = Date()) -> String {
        isRunning(at: date)
            ? L.f("status.running", MetroNetworkData.Service.headwayMinutes)
            : L.f("status.closed", hoursText)
    }

    static func statusText(at date: Date = Date()) -> String {
        isRunning(at: date)
            ? "Metro running now · every ~\(MetroNetworkData.Service.headwayMinutes) min"
            : "Metro closed now · runs \(hoursText)"
    }
}

// MARK: - Distance

enum DistanceFormatter {
    static func text(meters: Double) -> String {
        meters < 1000 ? "\(Int(meters.rounded())) m" : String(format: "%.1f km", meters / 1000)
    }
}

// MARK: - Navigation

@MainActor
enum AppRouter {
    /// Opens the journey planner, optionally pre-filled.
    static func openPlanner(from: MetroStation? = nil, to: MetroStation? = nil, on nav: UINavigationController?) {
        guard let nav else { return }
        let vc = PlanYourJournyVC()
        vc.preselectedFrom = from
        vc.preselectedTo = to
        nav.pushViewController(vc, animated: true)
    }

    /// Opens the map, optionally highlighting a journey or focusing a station.
    static func openMap(journey: Journey? = nil, focus station: MetroStation? = nil, on nav: UINavigationController?) {
        guard let nav else { return }
        let vc = MetroMapVC()
        vc.highlightedJourney = journey
        vc.focusedStation = station
        nav.pushViewController(vc, animated: true)
    }

    static func openStationList(on nav: UINavigationController?) {
        nav?.pushViewController(StationListVC(), animated: true)
    }
}
