//
//  MetroMapVC.swift
//  Patna Metro
//
//  Map of the network (built in code).
//   • Filter chips: All lines / Blue / Red
//   • Solid line = operational, dashed = under construction
//   • Tap a station: bottom card with name, lines, status, From here / To here / Directions
//   • Highlight a planned journey, focus a station, or pick a station (onPick)
//   • Locate me → nearest station
//

import UIKit
import MapKit

// MARK: - Overlay / annotation types

final class MetroPolyline: MKPolyline {
    var lineId: String = ""
    var lineColor: UIColor = .systemBlue
    var isOperational = true
    var isHighlight = false
    var isDimmed = false
}

final class StationAnnotation: NSObject, MKAnnotation {
    let station: MetroStation
    let lineColors: [UIColor]
    let isDimmed: Bool

    var coordinate: CLLocationCoordinate2D { station.coordinate }
    var title: String? { station.localizedName }

    init(station: MetroStation, lineColors: [UIColor], isDimmed: Bool) {
        self.station = station
        self.lineColors = lineColors
        self.isDimmed = isDimmed
    }
}

// MARK: - View controller

final class MetroMapVC: UIViewController {

    /// Set before showing to highlight a route.
    var highlightedJourney: Journey?
    /// Set before showing to zoom to a station.
    var focusedStation: MetroStation?
    /// Set to use the map as a station picker.
    var onPick: ((MetroStation) -> Void)?

    let mapView = MKMapView()
    private let repository = StationRepository.shared
    private var lineFilter: String?            // nil = all lines
    private var didInitialZoom = false
    private var selectedStation: MetroStation?

    private let filterStack = UIStackView(axis: .horizontal, spacing: 8)
    private let sheet = UIView()
    private let sheetBadge = UILabel(font: Theme.font(22, .bold, rounded: true), color: .white, align: .center)
    private let sheetTitle = UILabel(font: Theme.font(20, .bold, rounded: true), lines: 2)
    private let sheetSubtitle = UILabel(font: Theme.font(14), color: Theme.textSecondary)
    private let sheetChips = UIStackView(axis: .horizontal, spacing: 8)
    private let sheetButtons = UIStackView(axis: .horizontal, spacing: 10, distribution: .fillEqually)
    private let hintLabel = UILabel(L.s("map.tapHint"), font: Theme.font(14), color: Theme.textSecondary, lines: 0, align: .center)
    private var sheetHidden: NSLayoutConstraint!
    private var sheetShown: NSLayoutConstraint!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = onPick != nil ? L.s("plan.pickMap") : (highlightedJourney == nil ? L.s("map.title") : L.s("result.yourRoute"))
        view.backgroundColor = Theme.background

        view.addSubview(mapView)
        mapView.pinEdges(to: view)
        mapView.delegate = self
        mapView.pointOfInterestFilter = .excludingAll
        mapView.showsCompass = true
        mapView.register(StationAnnotationView.self, forAnnotationViewWithReuseIdentifier: StationAnnotationView.reuseId)

        let locate = UIBarButtonItem(image: UIImage(systemName: "location"), primaryAction: UIAction { [weak self] _ in self?.locateTapped() })
        locate.accessibilityLabel = L.s("map.nearest")
        let fit = UIBarButtonItem(image: UIImage(systemName: "arrow.up.left.and.arrow.down.right"), primaryAction: UIAction { [weak self] _ in self?.fitAll() })
        fit.accessibilityLabel = "Show whole network"
        navigationItem.rightBarButtonItems = [locate, fit]

        buildFilters()
        buildSheet()

        NotificationCenter.default.addObserver(self, selector: #selector(reloadMap), name: .stationsDidUpdate, object: nil)
        reloadMap()
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didInitialZoom else { return }
        didInitialZoom = true
        if let focusedStation {
            focus(on: focusedStation)
            showSheet(for: focusedStation)
        } else {
            fitAll()
        }
    }

    // MARK: Filters

    private func buildFilters() {
        view.addSubview(filterStack)
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            filterStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            filterStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16)
        ])
        filterStack.isHidden = highlightedJourney != nil
        renderFilters()
    }

    private func renderFilters() {
        filterStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var options: [(String?, String, UIColor)] = [(nil, L.s("map.all"), Theme.accent)]
        for line in repository.lines {
            options.append((line.id, line.localizedName, line.color))
        }
        for option in options {
            let selected = option.0 == lineFilter
            let chip = PMButton.chip(option.1, icon: "circle.fill", iconColor: option.2, selected: selected)
            chip.applyShadow(opacity: 0.08, radius: 6, y: 2)
            chip.accessibilityTraits = selected ? [.button, .selected] : [.button]
            chip.addAction(UIAction { [weak self] _ in
                Haptics.tap()
                self?.lineFilter = option.0
                self?.renderFilters()
                self?.reloadMap()
            }, for: .touchUpInside)
            filterStack.addArrangedSubview(chip)
        }
    }

    // MARK: Bottom sheet

    private func buildSheet() {
        sheet.backgroundColor = .white
        sheet.layer.cornerRadius = 26
        sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        sheet.applyShadow(opacity: 0.14, radius: 20, y: -6)
        view.addSubview(sheet)
        sheet.translatesAutoresizingMaskIntoConstraints = false

        let grabber = UIView()
        grabber.backgroundColor = UIColor(hex: "#D5DAE4")
        grabber.layer.cornerRadius = 2.5
        grabber.setSize(width: 40, height: 5)

        sheetBadge.layer.cornerRadius = 16
        sheetBadge.layer.masksToBounds = true
        sheetBadge.setSize(width: 52, height: 52)
        let titles = UIStackView([sheetTitle, sheetSubtitle], spacing: 2)
        let top = UIStackView([sheetBadge, titles], axis: .horizontal, spacing: 14, alignment: .center)
        let chipsRow = UIStackView([sheetChips, UIView()], axis: .horizontal)

        let grabberWrap = UIView()
        grabberWrap.addSubview(grabber)
        grabber.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([grabber.centerXAnchor.constraint(equalTo: grabberWrap.centerXAnchor),
                                     grabber.topAnchor.constraint(equalTo: grabberWrap.topAnchor),
                                     grabber.bottomAnchor.constraint(equalTo: grabberWrap.bottomAnchor)])
        let stack = UIStackView([grabberWrap, top, chipsRow, sheetButtons], spacing: 14)
        stack.setCustomSpacing(10, after: grabberWrap)
        sheet.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let swipe = UISwipeGestureRecognizer(target: self, action: #selector(hideSheet))
        swipe.direction = .down
        sheet.addGestureRecognizer(swipe)

        let shown = sheet.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        let hidden = sheet.topAnchor.constraint(equalTo: view.bottomAnchor, constant: 20)
        sheetShown = shown
        sheetHidden = hidden
        NSLayoutConstraint.activate([
            sheet.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sheet.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hidden,
            stack.topAnchor.constraint(equalTo: sheet.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: sheet.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: sheet.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: sheet.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])

        // Hint pill when nothing is selected
        let hint = UIView()
        hint.backgroundColor = UIColor.white.withAlphaComponent(0.95)
        hint.layer.cornerRadius = 14
        hint.applyShadow(opacity: 0.08, radius: 6, y: 2)
        hint.addSubview(hintLabel)
        hintLabel.pinEdges(to: hint, insets: UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14))
        view.addSubview(hint)
        hint.translatesAutoresizingMaskIntoConstraints = false
        hint.tag = 501
        NSLayoutConstraint.activate([
            hint.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hint.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            hint.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -40)
        ])
    }

    private func showSheet(for station: MetroStation) {
        selectedStation = station
        let colors = station.lineIds.compactMap { repository.line(id: $0)?.color }
        sheetBadge.backgroundColor = station.isInterchange ? Theme.navy : (colors.first ?? Theme.navy)
        sheetBadge.text = String(station.name.prefix(1))
        sheetTitle.text = station.localizedName
        sheetSubtitle.text = station.secondaryName

        sheetChips.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for lineId in station.lineIds {
            guard let line = repository.line(id: lineId) else { continue }
            sheetChips.addArrangedSubview(BadgeLabel(line.localizedName, color: line.color, background: line.color.withAlphaComponent(0.1)))
        }
        if station.isInterchange {
            sheetChips.addArrangedSubview(BadgeLabel(L.s("stations.interchange"), color: Theme.navy, background: UIColor(hex: "#EEF2FA")))
        }
        sheetChips.addArrangedSubview(station.status.isOpen
            ? BadgeLabel(station.status.localizedText, color: Theme.green, background: Theme.greenBg)
            : BadgeLabel(station.status.localizedText, color: UIColor(hex: "#8A5A0E"), background: Theme.warningBg))

        sheetButtons.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if let onPick {
            let select = PMButton.primary(L.s("map.select"), icon: "checkmark")
            select.addAction(UIAction { _ in onPick(station) }, for: .touchUpInside)
            sheetButtons.addArrangedSubview(select)
        } else {
            let from = PMButton.secondary(L.s("map.fromHere"), filled: true)
            from.addAction(UIAction { [weak self] _ in AppRouter.openPlanner(from: station, on: self?.navigationController) }, for: .touchUpInside)
            let to = PMButton.secondary(L.s("map.toHere"), filled: false)
            to.addAction(UIAction { [weak self] _ in AppRouter.openPlanner(to: station, on: self?.navigationController) }, for: .touchUpInside)
            let directions = PMButton.circle("figure.walk", tint: Theme.navy, background: UIColor(hex: "#EEF2FA"), size: 50, label: L.s("map.directions"))
            directions.addAction(UIAction { _ in Self.openInAppleMaps(station) }, for: .touchUpInside)
            let pair = UIStackView([from, to], axis: .horizontal, spacing: 10, distribution: .fillEqually)
            sheetButtons.addArrangedSubview(pair)
            sheetButtons.distribution = .fill
            sheetButtons.addArrangedSubview(directions)
        }

        view.viewWithTag(501)?.isHidden = true
        sheetHidden.isActive = false
        sheetShown.isActive = true
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0.3) {
            self.view.layoutIfNeeded()
        }
    }

    @objc private func hideSheet() {
        selectedStation = nil
        sheetShown.isActive = false
        sheetHidden.isActive = true
        view.viewWithTag(501)?.isHidden = false
        mapView.selectedAnnotations.forEach { mapView.deselectAnnotation($0, animated: true) }
        UIView.animate(withDuration: 0.25) { self.view.layoutIfNeeded() }
    }

    // MARK: Drawing

    @objc private func reloadMap() {
        mapView.removeOverlays(mapView.overlays)
        mapView.removeAnnotations(mapView.annotations.filter { $0 is StationAnnotation })

        let journeyIds = Set(highlightedJourney?.allStations.map(\.id) ?? [])
        let isHighlighting = highlightedJourney != nil

        for line in repository.lines {
            let stations = repository.stations(onLine: line.id)
            guard stations.count > 1 else { continue }
            let dimmed = isHighlighting || (lineFilter != nil && lineFilter != line.id)

            var run: [MetroStation] = [stations[0]]
            var runOperational = stations[0].status.isOpen && stations[1].status.isOpen
            for (a, b) in zip(stations, stations.dropFirst()) {
                let segmentOperational = a.status.isOpen && b.status.isOpen
                if segmentOperational != runOperational {
                    addPolyline(run, line: line, operational: runOperational, dimmed: dimmed)
                    run = [a]
                    runOperational = segmentOperational
                }
                run.append(b)
            }
            addPolyline(run, line: line, operational: runOperational, dimmed: dimmed)
        }

        if let journey = highlightedJourney {
            for leg in journey.legs {
                let coords = leg.stations.map(\.coordinate)
                let polyline = MetroPolyline(coordinates: coords, count: coords.count)
                polyline.lineColor = leg.line.color
                polyline.isHighlight = true
                mapView.addOverlay(polyline, level: .aboveLabels)
            }
        }

        let annotations = repository.stations.map { station -> StationAnnotation in
            let colors = station.lineIds.compactMap { repository.line(id: $0)?.color }
            let outOfFilter = lineFilter != nil && !station.lineIds.contains(lineFilter!)
            return StationAnnotation(station: station,
                                     lineColors: colors.isEmpty ? [.gray] : colors,
                                     isDimmed: (isHighlighting && !journeyIds.contains(station.id)) || outOfFilter)
        }
        mapView.addAnnotations(annotations)
    }

    private func addPolyline(_ stations: [MetroStation], line: MetroLine, operational: Bool, dimmed: Bool) {
        guard stations.count > 1 else { return }
        let coords = stations.map(\.coordinate)
        let polyline = MetroPolyline(coordinates: coords, count: coords.count)
        polyline.lineId = line.id
        polyline.lineColor = line.color
        polyline.isOperational = operational
        polyline.isDimmed = dimmed
        mapView.addOverlay(polyline, level: .aboveRoads)
    }

    // MARK: Camera

    private func fitAll() {
        var stations = highlightedJourney?.allStations ?? repository.stations
        if highlightedJourney == nil, let lineFilter {
            stations = repository.stations(onLine: lineFilter)
        }
        guard !stations.isEmpty else { return }
        let rect = stations.reduce(MKMapRect.null) { rect, station in
            let p = MKMapPoint(station.coordinate)
            return rect.union(MKMapRect(x: p.x, y: p.y, width: 1, height: 1))
        }
        mapView.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 90, left: 40, bottom: 120, right: 40), animated: true)
    }

    private func focus(on station: MetroStation) {
        mapView.setRegion(MKCoordinateRegion(center: station.coordinate, latitudinalMeters: 2500, longitudinalMeters: 2500), animated: true)
    }

    // MARK: Location

    private func locateTapped() {
        Task { @MainActor in
            do {
                let location = try await LocationService.shared.currentLocation()
                mapView.showsUserLocation = true
                guard let nearest = repository.nearestStation(to: location) else { return }
                let points = [location.coordinate, nearest.station.coordinate].map { MKMapPoint($0) }
                let rect = points.reduce(MKMapRect.null) { $0.union(MKMapRect(x: $1.x, y: $1.y, width: 1, height: 1)) }
                mapView.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 120, left: 60, bottom: 260, right: 60), animated: true)
                showSheet(for: nearest.station)
                sheetSubtitle.text = L.f("map.away", DistanceFormatter.text(meters: nearest.distance)) + " · " + nearest.station.secondaryName
            } catch {
                showError(error)
            }
        }
    }

    static func openInAppleMaps(_ station: MetroStation) {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: station.coordinate))
        item.name = "\(station.name) Metro Station"
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

// MARK: - MKMapViewDelegate

extension MetroMapVC: MKMapViewDelegate {

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard let stationAnnotation = annotation as? StationAnnotation else { return nil }
        return mapView.dequeueReusableAnnotationView(withIdentifier: StationAnnotationView.reuseId, for: stationAnnotation)
    }

    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard let annotation = view.annotation as? StationAnnotation else { return }
        Haptics.tap()
        showSheet(for: annotation.station)
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        guard let polyline = overlay as? MetroPolyline else { return MKOverlayRenderer(overlay: overlay) }
        let renderer = MKPolylineRenderer(polyline: polyline)
        renderer.lineCap = .round
        renderer.lineJoin = .round
        if polyline.isHighlight {
            renderer.strokeColor = polyline.lineColor
            renderer.lineWidth = 8
        } else {
            let alpha: CGFloat = polyline.isDimmed ? 0.2 : (polyline.isOperational ? 1 : 0.6)
            renderer.strokeColor = polyline.lineColor.withAlphaComponent(alpha)
            renderer.lineWidth = polyline.isOperational ? 6 : 4
            if !polyline.isOperational { renderer.lineDashPattern = [8, 6] }
        }
        return renderer
    }
}

// MARK: - Station marker view

final class StationAnnotationView: MKAnnotationView {

    static let reuseId = "StationAnnotationView"
    private static var imageCache: [String: UIImage] = [:]

    override var annotation: MKAnnotation? {
        didSet { configure() }
    }

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        canShowCallout = false
        collisionMode = .circle
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    private func configure() {
        guard let annotation = annotation as? StationAnnotation else { return }
        let station = annotation.station

        // Interchanges & terminals always visible; others hide when crowded.
        displayPriority = station.isInterchange ? .required : .defaultHigh
        alpha = annotation.isDimmed ? 0.45 : 1

        let key = "\(station.id)|\(station.localizedName)|\(station.status.rawValue)|\(annotation.lineColors.map { $0.description })"
        let image: UIImage
        if let cached = Self.imageCache[key] {
            image = cached
        } else {
            image = Self.renderMarker(name: station.localizedName, colors: annotation.lineColors, operational: station.status.isOpen)
            Self.imageCache[key] = image
        }
        self.image = image
        // Anchor: centre of the circle sits on the coordinate.
        centerOffset = CGPoint(x: 0, y: image.size.height / 2 - 13)
        accessibilityLabel = "\(station.localizedName), \(station.status.localizedText)"
    }

    private static func renderMarker(name: String, colors: [UIColor], operational: Bool) -> UIImage {
        let circle: CGFloat = 26
        let font = UIFont.systemFont(ofSize: 11, weight: .semibold)
        let textSize = (name as NSString).size(withAttributes: [.font: font])
        let labelSize = CGSize(width: ceil(textSize.width) + 10, height: 18)
        let width = max(circle, labelSize.width)
        let size = CGSize(width: width, height: circle + 3 + labelSize.height)

        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let circleRect = CGRect(x: (width - circle) / 2, y: 0, width: circle, height: circle)

            // White fill
            UIColor.white.setFill()
            cg.fillEllipse(in: circleRect)

            // Ring: one colour, or split colours for interchange
            let ringRect = circleRect.insetBy(dx: 2.5, dy: 2.5)
            let center = CGPoint(x: ringRect.midX, y: ringRect.midY)
            let radius = ringRect.width / 2
            let step = (2 * CGFloat.pi) / CGFloat(max(colors.count, 1))
            for (i, color) in colors.enumerated() {
                let path = UIBezierPath(arcCenter: center, radius: radius,
                                        startAngle: -.pi / 2 + step * CGFloat(i),
                                        endAngle: -.pi / 2 + step * CGFloat(i + 1), clockwise: true)
                path.lineWidth = 5
                if !operational { path.setLineDash([3, 2], count: 2, phase: 0) }
                color.withAlphaComponent(operational ? 1 : 0.7).setStroke()
                path.stroke()
            }

            // Centre dot
            let dot = circleRect.insetBy(dx: 9, dy: 9)
            (operational ? UIColor.black : UIColor.gray).setFill()
            cg.fillEllipse(in: dot)

            // Name label
            let labelRect = CGRect(x: (width - labelSize.width) / 2, y: circle + 3,
                                   width: labelSize.width, height: labelSize.height)
            let bubble = UIBezierPath(roundedRect: labelRect, cornerRadius: 6)
            UIColor.white.withAlphaComponent(0.95).setFill()
            bubble.fill()
            UIColor.lightGray.setStroke()
            bubble.lineWidth = 0.5
            bubble.stroke()

            let textRect = CGRect(x: labelRect.minX, y: labelRect.minY + (labelRect.height - textSize.height) / 2,
                                  width: labelRect.width, height: textSize.height)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            (name as NSString).draw(in: textRect, withAttributes: [
                .font: font,
                .foregroundColor: operational ? UIColor.black : UIColor.darkGray,
                .paragraphStyle: paragraph
            ])
        }
    }
}
