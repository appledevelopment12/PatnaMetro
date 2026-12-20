//
//  PlaceDetailVC.swift
//  Patna Metro
//
//  One place: photo, about, timings/entry/best time, nearest metro with
//  "Plan metro route to here", small map, nearby places, Directions & Share.
//

import UIKit
import MapKit

final class PlaceDetailVC: UIViewController {

    private let placeId: String
    private let repository = PlaceRepository.shared
    private let scrollView = ButtonFriendlyScrollView()
    private let heartButton = UIButton(type: .custom)

    private var place: Place? { repository.place(id: placeId) }

    init(placeId: String) {
        self.placeId = placeId
        super.init(nibName: nil, bundle: nil)
        hidesBottomBarWhenPushed = true
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        guard let place else {
            showAlert(message: L.s("explore.empty"))
            return
        }
        buildLayout(place)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    // MARK: Layout

    private func buildLayout(_ place: Place) {
        // Bottom bar
        let bottom = UIView()
        bottom.backgroundColor = .white
        bottom.layer.borderColor = Theme.border.cgColor
        bottom.layer.borderWidth = 1
        view.addSubview(bottom)
        bottom.translatesAutoresizingMaskIntoConstraints = false
        let directions = PMButton.secondary(L.s("place.directions"), icon: "location.north.line", filled: true)
        directions.addAction(UIAction { _ in MapsLauncher.open(place) }, for: .touchUpInside)
        let share = PMButton.circle("square.and.arrow.up", tint: Theme.navy, background: .white, size: 52, label: L.s("place.share"))
        share.layer.borderWidth = 1.5
        share.layer.borderColor = Theme.navy.cgColor
        share.layer.cornerRadius = 16
        share.addAction(UIAction { [weak self, weak share] _ in self?.share(place, from: share) }, for: .touchUpInside)
        let buttons = UIStackView([directions, share], axis: .horizontal, spacing: 10)
        bottom.addSubview(buttons)
        buttons.translatesAutoresizingMaskIntoConstraints = false

        // Scroll content
        view.insertSubview(scrollView, belowSubview: bottom)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.alwaysBounceVertical = true

        let hero = UIImageView()
        hero.contentMode = .scaleAspectFill
        hero.clipsToBounds = true
        ImageLoader.load(into: hero, asset: place.image, url: place.remoteImageURL)
        hero.isAccessibilityElement = true
        hero.accessibilityLabel = place.localizedName
        scrollView.addSubview(hero)
        hero.translatesAutoresizingMaskIntoConstraints = false

        let sheet = UIView()
        sheet.backgroundColor = Theme.background
        sheet.layer.cornerRadius = 28
        sheet.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        scrollView.addSubview(sheet)
        sheet.translatesAutoresizingMaskIntoConstraints = false

        let content = UIStackView(spacing: 18)
        sheet.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false

        // Title block
        let kindChip = BadgeLabel(place.localizedKind, color: UIColor(hex: "#8A5A0E"), background: UIColor(hex: "#FDF1DF"))
        let catChip = BadgeLabel(L.s(place.category.titleKey), color: Theme.navy, background: UIColor(hex: "#EEF2FA"))
        let chips = UIStackView([kindChip, catChip, UIView()], axis: .horizontal, spacing: 6)
        let name = UILabel(place.localizedName, font: Theme.font(28, .bold, rounded: true), lines: 0)
        name.accessibilityTraits = .header
        let titleStack = UIStackView([chips, name], spacing: 6)
        if !place.secondaryName.isEmpty {
            titleStack.addArrangedSubview(UILabel(place.secondaryName, font: Theme.font(15), color: Theme.textSecondary))
        }
        content.addArrangedSubview(titleStack)
        content.addArrangedSubview(UILabel(place.localizedAbout, font: Theme.font(15), color: UIColor(hex: "#33405C"), lines: 0))

        // Facts grid
        let facts: [(String, String?)] = [
            (L.s("place.timings"), place.localizedTimings),
            (L.s("place.entry"), place.entry),
            (L.s("place.bestTime"), place.localizedBestTime),
            (L.s("place.duration"), place.localizedDuration)
        ]
        let shownFacts = facts.compactMap { fact -> (String, String)? in
            guard let value = fact.1, !value.isEmpty else { return nil }
            return (fact.0, value)
        }
        if !shownFacts.isEmpty {
            let grid = UIStackView(spacing: 10)
            for pair in stride(from: 0, to: shownFacts.count, by: 2) {
                let row = UIStackView(axis: .horizontal, spacing: 10, distribution: .fillEqually)
                for fact in shownFacts[pair..<min(pair + 2, shownFacts.count)] {
                    let box = UIView()
                    box.applyCardStyle(radius: 16)
                    let stack = UIStackView([UILabel(fact.0, font: Theme.font(12), color: Theme.textSecondary),
                                             UILabel(fact.1, font: Theme.font(15, .semibold), lines: 0)], spacing: 2)
                    box.addSubview(stack)
                    stack.pinEdges(to: box, insets: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
                    row.addArrangedSubview(box)
                }
                if shownFacts.count % 2 == 1 && pair + 1 >= shownFacts.count { row.addArrangedSubview(UIView()) }
                grid.addArrangedSubview(row)
            }
            content.addArrangedSubview(grid)
        }

        // Nearest metro + map
        if let info = repository.nearestStation(to: place) {
            content.addArrangedSubview(makeMetroCard(info))
            content.addArrangedSubview(makeMap(place: place, station: info.station))
        }

        // Nearby
        let nearby = repository.nearby(place)
        if !nearby.isEmpty {
            let row = HorizontalRow(inset: 0)
            row.heightAnchor.constraint(equalToConstant: 206).isActive = true
            row.setItems(nearby.map { other in
                let card = PlaceCardButton(place: other, width: 160)
                card.addAction(UIAction { [weak self] _ in
                    self?.navigationController?.pushViewController(PlaceDetailVC(placeId: other.id), animated: true)
                }, for: .touchUpInside)
                return card
            })
            content.addArrangedSubview(UIStackView([SectionHeader(L.s("place.nearby")), row], spacing: 10))
        }
        content.addArrangedSubview(UILabel(L.s("place.sampleNote"), font: Theme.font(12), color: Theme.textMuted, lines: 0))

        // Floating top buttons (stay on screen while scrolling)
        let back = PMButton.circle("chevron.left", tint: Theme.navy, background: UIColor.white.withAlphaComponent(0.95), label: "Back")
        back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)
        var heart = UIButton.Configuration.filled()
        heart.baseBackgroundColor = UIColor.white.withAlphaComponent(0.95)
        heart.cornerStyle = .capsule
        heartButton.configuration = heart
        heartButton.setSize(width: 44, height: 44)
        heartButton.accessibilityLabel = L.s("place.save")
        heartButton.addAction(UIAction { [weak self] _ in
            Haptics.tap()
            self?.repository.toggleFavorite(place)
            self?.updateHeart(place)
        }, for: .touchUpInside)
        updateHeart(place)
        let topBar = UIStackView([back, UIView(), heartButton], axis: .horizontal, alignment: .center)
        view.addSubview(topBar)
        topBar.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: -1),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: 1),
            bottom.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 1),
            buttons.topAnchor.constraint(equalTo: bottom.topAnchor, constant: 14),
            buttons.leadingAnchor.constraint(equalTo: bottom.leadingAnchor, constant: 21),
            buttons.trailingAnchor.constraint(equalTo: bottom.trailingAnchor, constant: -21),
            buttons.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),

            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottom.topAnchor),

            scrollView.contentLayoutGuide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            hero.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            hero.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor),
            hero.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor),
            hero.heightAnchor.constraint(equalToConstant: 300),

            sheet.topAnchor.constraint(equalTo: hero.bottomAnchor, constant: -28),
            sheet.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor),
            sheet.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor),
            sheet.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),

            content.topAnchor.constraint(equalTo: sheet.topAnchor, constant: 22),
            content.leadingAnchor.constraint(equalTo: sheet.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: sheet.trailingAnchor, constant: -20),
            content.bottomAnchor.constraint(equalTo: sheet.bottomAnchor, constant: -24),

            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }

    private func makeMetroCard(_ info: NearestStationInfo) -> UIView {
        let station = info.station
        let card = UIView()
        card.applyCardStyle(radius: 20)
        let color = station.isInterchange ? Theme.navy : Theme.lineColor(station.lineIds.first ?? "")
        let badge = UILabel("M", font: Theme.font(18, .bold, rounded: true), color: .white, align: .center)
        badge.backgroundColor = color
        badge.layer.cornerRadius = 12
        badge.layer.masksToBounds = true
        badge.setSize(width: 44, height: 44)
        let lines = station.lineIds.compactMap { StationRepository.shared.line(id: $0)?.localizedName }.joined(separator: " + ")
        let texts = UIStackView([UILabel(station.localizedName, font: Theme.font(16, .semibold)),
                                 UILabel(lines + " · " + L.f("place.walk", info.distanceText, info.walkMinutes),
                                         font: Theme.font(13), color: Theme.textSecondary, lines: 0)], spacing: 2)
        let status = station.status.isOpen
            ? BadgeLabel(station.status.localizedText, color: Theme.green, background: Theme.greenBg)
            : BadgeLabel(station.status.localizedText, color: Theme.textSecondary, background: UIColor(hex: "#EEF0F4"))
        let row = UIStackView([badge, texts, status], axis: .horizontal, spacing: 12, alignment: .center)

        let plan = PMButton.primary(L.s("place.planMetro"))
        plan.addAction(UIAction { [weak self] _ in
            AppRouter.openPlanner(to: station, on: self?.navigationController)
        }, for: .touchUpInside)
        let stack = UIStackView([UILabel(L.s("place.nearest"), font: Theme.font(13, .semibold), color: Theme.textSecondary), row, plan], spacing: 12)
        card.addSubview(stack)
        stack.pinEdges(to: card, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        return card
    }

    private func makeMap(place: Place, station: MetroStation) -> UIView {
        let map = MKMapView()
        map.isUserInteractionEnabled = false
        map.pointOfInterestFilter = .excludingAll
        map.layer.cornerRadius = 20
        map.layer.borderWidth = 1
        map.layer.borderColor = Theme.border.cgColor
        map.setSize(height: 180)
        if let coordinate = place.coordinate {
            let pin = MKPointAnnotation()
            pin.coordinate = coordinate
            pin.title = place.localizedName
            let stop = MKPointAnnotation()
            stop.coordinate = station.coordinate
            stop.title = station.localizedName
            map.addAnnotations([pin, stop])
            let points = [coordinate, station.coordinate].map { MKMapPoint($0) }
            let rect = points.reduce(MKMapRect.null) { $0.union(MKMapRect(x: $1.x, y: $1.y, width: 1, height: 1)) }
            map.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 50, left: 50, bottom: 40, right: 50), animated: false)
        }
        map.accessibilityLabel = "\(place.localizedName), \(station.localizedName)"
        return map
    }

    private func updateHeart(_ place: Place) {
        let saved = repository.isFavorite(place)
        heartButton.configuration?.image = UIImage(systemName: saved ? "heart.fill" : "heart")?
            .withTintColor(Theme.redLine, renderingMode: .alwaysOriginal)
        heartButton.accessibilityTraits = saved ? [.button, .selected] : [.button]
    }

    private func share(_ place: Place, from source: UIView?) {
        var text = "\(place.localizedName) – \(place.localizedKind)\n"
        if let info = repository.nearestStation(to: place) {
            text += "\(L.s("place.nearest")): \(info.station.localizedName) (~\(info.distanceText))\n"
        }
        if let c = place.coordinate {
            text += "https://maps.apple.com/?ll=\(c.latitude),\(c.longitude)&q=\(place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        }
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = source ?? view
        present(activity, animated: true)
    }
}
