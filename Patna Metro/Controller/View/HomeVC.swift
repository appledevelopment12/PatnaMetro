//
//  HomeVC.swift
//  Patna Metro
//
//  Home (V2): header + search, 2×2 quick actions, metro line cards,
//  Explore Patna auto-slider, Places to visit, Food & shopping, fares & timings.
//

import UIKit

final class HomeVC: UIViewController {

    private let repository = StationRepository.shared
    private let places = PlaceRepository.shared
    private let scrollView = ButtonFriendlyScrollView()
    private let statusLabel = UILabel(font: Theme.font(13, .medium), color: UIColor(hex: "#BFF5D3"))
    private let statusDot = UIView()
    private let banners = BannerCarouselView()
    private let lineCards = UIStackView(axis: .horizontal, spacing: 12, distribution: .fillEqually)
    private let visitRow = HorizontalRow()
    private let foodRow = HorizontalRow()
    private var headerTopConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        buildLayout()
        NotificationCenter.default.addObserver(self, selector: #selector(reloadData), name: .stationsDidUpdate, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reloadPlaces), name: .placesDidUpdate, object: nil)
        reloadData()
        reloadPlaces()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        updateStatus()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        headerTopConstraint?.constant = view.safeAreaInsets.top + 12
        scrollView.contentInset.bottom = view.safeAreaInsets.bottom
        scrollView.verticalScrollIndicatorInsets.bottom = view.safeAreaInsets.bottom
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    deinit { NotificationCenter.default.removeObserver(self) }

    private var tabs: MainTabBarController? { tabBarController as? MainTabBarController }

    // MARK: Layout

    private func buildLayout() {
        view.addSubview(scrollView)
        scrollView.pinEdges(to: view)
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true

        let page = UIView()
        scrollView.addSubview(page)
        page.pinEdges(to: scrollView)
        page.widthAnchor.constraint(equalTo: scrollView.widthAnchor).isActive = true

        // Header
        let header = NavyHeaderView()
        header.clipsToBounds = true
        page.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false
        page.addOverscrollFill(above: header)

        let skyline = UIImageView(image: SplashVC.skylineImage(width: 390))
        skyline.alpha = 0.14
        skyline.contentMode = .scaleAspectFill
        header.addSubview(skyline)
        skyline.translatesAutoresizingMaskIntoConstraints = false

        let greeting = UILabel(greetingText(), font: Theme.font(14), color: UIColor.white.withAlphaComponent(0.72))
        let title = UILabel(L.s("app.name"), font: Theme.font(26, .bold, rounded: true), color: .white)
        title.accessibilityTraits = .header
        let titles = UIStackView([greeting, title], spacing: 2)
        let topRow = UIStackView([titles, UIView(), PMButton.languageToggle(onDark: true)], axis: .horizontal, spacing: 8, alignment: .center)

        statusDot.setSize(width: 8, height: 8)
        statusDot.layer.cornerRadius = 4
        let statusPill = UIStackView([statusDot, statusLabel], axis: .horizontal, spacing: 8, alignment: .center)
        statusPill.isLayoutMarginsRelativeArrangement = true
        statusPill.layoutMargins = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        statusPill.backgroundColor = UIColor(red: 0.18, green: 0.8, blue: 0.44, alpha: 0.16)
        statusPill.layer.cornerRadius = 14

        let headerStack = UIStackView([topRow, statusPill], spacing: 14, alignment: .leading)
        topRow.widthAnchor.constraint(equalTo: headerStack.widthAnchor).isActive = true
        header.addSubview(headerStack)
        headerStack.translatesAutoresizingMaskIntoConstraints = false

        let search = makeSearchBar()
        page.addSubview(search)

        // Sections
        let content = UIStackView(spacing: 28)
        content.addArrangedSubview(makeQuickActions())
        content.addArrangedSubview(UIStackView([SectionHeader(L.s("home.lines")), lineCards], spacing: 12))
        content.addArrangedSubview(UIStackView([
            SectionHeader(L.s("home.explore"), action: (L.s("common.seeAll"), { [weak self] in self?.tabs?.selectTab(.explore) })),
            banners
        ], spacing: 12))
        content.addArrangedSubview(makeBand(title: L.s("home.visit"), row: visitRow, color: UIColor(hex: "#E8F1FC"), category: .tourist))
        content.addArrangedSubview(makeBand(title: L.s("home.food"), row: foodRow, color: UIColor(hex: "#FFF1DC"), category: .food))
        content.addArrangedSubview(makeFareAndTimings())
        page.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false

        let headerTop = headerStack.topAnchor.constraint(equalTo: page.topAnchor, constant: 12)
        headerTopConstraint = headerTop
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: page.topAnchor),
            header.leadingAnchor.constraint(equalTo: page.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: page.trailingAnchor),
            skyline.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            skyline.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            skyline.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: 30),
            skyline.heightAnchor.constraint(equalToConstant: 140),

            headerTop,
            headerStack.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 24),
            headerStack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -24),
            header.bottomAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 58),

            search.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 20),
            search.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -20),
            search.centerYAnchor.constraint(equalTo: header.bottomAnchor, constant: -14),
            search.heightAnchor.constraint(equalToConstant: 60),

            content.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 24),
            content.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -20),
            content.bottomAnchor.constraint(equalTo: page.bottomAnchor, constant: -28)
        ])

        banners.items = makeBanners()
    }

    private func makeSearchBar() -> UIView {
        let button = UIButton(type: .custom)
        button.applyCardStyle(radius: 18, border: false)
        button.applyShadow()
        button.accessibilityLabel = L.s("home.where")
        button.translatesAutoresizingMaskIntoConstraints = false
        let icon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        icon.tintColor = Theme.navy
        let label = UILabel(L.s("home.where"), font: Theme.font(16), color: Theme.textSecondary)
        let go = IconTile(symbol: "arrow.right", tint: Theme.navy, background: Theme.accent, size: 36, radius: 12, pointSize: 15)
        let row = UIStackView([icon, label, UIView(), go], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        button.addSubview(row)
        row.pinEdges(to: button, insets: UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 12))
        button.addAction(UIAction { [weak self] _ in self?.tabs?.selectTab(.plan) }, for: .touchUpInside)
        return button
    }

    /// 2×2 big tinted cards.
    private func makeQuickActions() -> UIView {
        let stationCount = repository.stations.count
        let items: [(String, String, String, UIColor, UIColor, () -> Void)] = [
            (L.s("home.quick.plan"), L.s("home.quick.plan.sub"), "point.topleft.down.to.point.bottomright.curvepath",
             Theme.blueLine, UIColor(hex: "#E8F1FC"), { [weak self] in self?.tabs?.selectTab(.plan) }),
            (L.s("home.quick.map"), L.s("home.quick.map.sub"), "map",
             UIColor(hex: "#B3261E"), UIColor(hex: "#FCECEA"), { [weak self] in self?.tabs?.selectTab(.map) }),
            (L.s("home.quick.stations"), L.f("home.quick.stations.sub", stationCount), "list.bullet",
             Theme.navy, UIColor(hex: "#E6EBF5"), { [weak self] in AppRouter.openStationList(on: self?.navigationController) }),
            (L.s("home.quick.nearest.title"), L.s("home.quick.nearest.sub"), "location",
             Theme.warningIcon, UIColor(hex: "#FDF1DF"), { [weak self] in self?.showNearest() })
        ]
        let grid = UIStackView(spacing: 12)
        for pair in stride(from: 0, to: items.count, by: 2) {
            let row = UIStackView(axis: .horizontal, spacing: 12, distribution: .fillEqually)
            for item in items[pair..<min(pair + 2, items.count)] {
                row.addArrangedSubview(makeActionCard(title: item.0, subtitle: item.1, symbol: item.2, tint: item.3, background: item.4, action: item.5))
            }
            grid.addArrangedSubview(row)
        }
        return grid
    }

    private func makeActionCard(title: String, subtitle: String, symbol: String, tint: UIColor, background: UIColor, action: @escaping () -> Void) -> UIView {
        let card = UIButton(type: .custom)
        card.backgroundColor = background
        card.layer.cornerRadius = 20
        card.layer.cornerCurve = .continuous
        card.clipsToBounds = true
        card.heightAnchor.constraint(greaterThanOrEqualToConstant: 132).isActive = true

        // Big faded icon in the corner (decoration).
        let decor = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 72, weight: .regular)))
        decor.tintColor = tint.withAlphaComponent(0.12)
        card.addSubview(decor)
        decor.translatesAutoresizingMaskIntoConstraints = false

        let tile = IconTile(symbol: symbol, tint: tint, background: .white, size: 48, radius: 14, pointSize: 20)
        tile.applyShadow(opacity: 0.08, radius: 6, y: 3)
        let titleLabel = UILabel(title, font: Theme.font(16, .semibold, rounded: true), lines: 2)
        let subLabel = UILabel(subtitle, font: Theme.font(13), color: Theme.textSecondary, lines: 2)
        let texts = UIStackView([titleLabel, subLabel], spacing: 2)
        let stack = UIStackView([tile, UIView(), texts], spacing: 12, alignment: .leading)
        stack.isUserInteractionEnabled = false
        card.addSubview(stack)
        stack.pinEdges(to: card, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        NSLayoutConstraint.activate([
            decor.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: 18),
            decor.topAnchor.constraint(equalTo: card.topAnchor, constant: -14)
        ])
        card.accessibilityLabel = "\(title). \(subtitle)"
        card.addAction(UIAction { _ in Haptics.tap(); action() }, for: .touchUpInside)
        return card
    }

    /// Full-width coloured band with a title, "See all" and a horizontal row of cards.
    private func makeBand(title: String, row: HorizontalRow, color: UIColor, category: PlaceCategory) -> UIView {
        let band = UIView()
        band.backgroundColor = color
        let header = SectionHeader(title, action: (L.s("common.seeAll"), { [weak self] in self?.openExplore(category) }))
        row.heightAnchor.constraint(equalToConstant: 206).isActive = true
        let stack = UIStackView([header, row], spacing: 12)
        band.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        header.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: band.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: band.bottomAnchor, constant: -18),
            stack.leadingAnchor.constraint(equalTo: band.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: band.trailingAnchor),
            header.leadingAnchor.constraint(equalTo: stack.leadingAnchor, constant: 20),
            header.trailingAnchor.constraint(equalTo: stack.trailingAnchor, constant: -20)
        ])
        // Bleed to the screen edges (content has 20 pt side margins).
        let wrapper = UIView()
        wrapper.addSubview(band)
        band.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            band.topAnchor.constraint(equalTo: wrapper.topAnchor),
            band.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor),
            band.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: -20),
            band.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor, constant: 20)
        ])
        return wrapper
    }

    private func makeFareAndTimings() -> UIView {
        let fare = UIView()
        fare.backgroundColor = Theme.navy
        fare.layer.cornerRadius = 18
        let fareStack = UIStackView([
            UILabel(L.s("home.fares"), font: Theme.font(13, .semibold), color: Theme.accent),
            UILabel("₹15 – ₹30", font: Theme.font(24, .bold, rounded: true), color: .white),
            UILabel(L.s("home.fareNote"), font: Theme.font(12), color: UIColor.white.withAlphaComponent(0.75), lines: 0)
        ], spacing: 4)
        fare.addSubview(fareStack)
        fareStack.pinEdges(to: fare, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))

        let timing = UIView()
        timing.applyCardStyle()
        let timingStack = UIStackView([
            UILabel(L.s("home.timings"), font: Theme.font(13, .semibold), color: Theme.blueLine),
            UILabel(MetroServiceStatus.hoursText, font: Theme.font(20, .bold, rounded: true), lines: 0),
            UILabel(L.f("home.frequency", MetroNetworkData.Service.headwayMinutes), font: Theme.font(12), color: Theme.textSecondary, lines: 0)
        ], spacing: 4)
        timing.addSubview(timingStack)
        timingStack.pinEdges(to: timing, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        return UIStackView([fare, timing], axis: .horizontal, spacing: 12, distribution: .fillEqually)
    }

    // MARK: Data

    @objc private func reloadData() {
        updateStatus()
        reloadLineCards()
    }

    @objc private func reloadPlaces() {
        visitRow.setItems(placeCards(places.places(in: .tourist)))
        foodRow.setItems(placeCards(places.places(in: .food) + places.places(in: .shopping)))
    }

    private func placeCards(_ list: [Place]) -> [UIView] {
        list.map { place in
            let card = PlaceCardButton(place: place)
            card.addAction(UIAction { [weak self] _ in
                Haptics.tap()
                self?.navigationController?.pushViewController(PlaceDetailVC(placeId: place.id), animated: true)
            }, for: .touchUpInside)
            return card
        }
    }

    private func updateStatus() {
        statusLabel.text = MetroServiceStatus.localizedStatusText()
        statusDot.backgroundColor = MetroServiceStatus.isRunning() ? UIColor(hex: "#3DDC84") : Theme.accent
    }

    private func reloadLineCards() {
        lineCards.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for line in repository.lines.sorted(by: { $0.id < $1.id }) {
            let stations = repository.stations(onLine: line.id)
            let open = stations.filter(\.status.isOpen).count
            let card = UIButton(type: .custom)
            card.backgroundColor = line.color
            card.layer.cornerRadius = 20
            card.layer.cornerCurve = .continuous

            let badge = UILabel(String(line.name.prefix(1)), font: Theme.font(14, .bold, rounded: true), color: .white, align: .center)
            badge.backgroundColor = UIColor.white.withAlphaComponent(0.2)
            badge.layer.cornerRadius = 9
            badge.layer.masksToBounds = true
            badge.setSize(width: 30, height: 30)
            let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
            chevron.tintColor = .white
            let top = UIStackView([badge, UIView(), chevron], axis: .horizontal, alignment: .center)

            let first = stations.first?.localizedName ?? ""
            let last = stations.last?.localizedName ?? ""
            let progress = UIProgressView(progressViewStyle: .default)
            progress.progressTintColor = .white
            progress.trackTintColor = UIColor.white.withAlphaComponent(0.25)
            progress.progress = stations.isEmpty ? 0 : max(Float(open) / Float(stations.count), 0.03)
            progress.setSize(height: 6)
            progress.layer.cornerRadius = 3
            progress.clipsToBounds = true
            let count = open > 0 ? L.f("home.lineCount", stations.count, open) : L.f("home.lineSoon", stations.count)

            let stack = UIStackView([
                top,
                UILabel(line.localizedName, font: Theme.font(18, .bold, rounded: true), color: .white),
                UILabel("\(first) ↔ \(last)", font: Theme.font(12), color: UIColor.white.withAlphaComponent(0.9), lines: 2),
                progress,
                UILabel(count, font: Theme.font(12, .semibold), color: .white, lines: 2)
            ], spacing: 6)
            stack.isUserInteractionEnabled = false
            card.addSubview(stack)
            stack.pinEdges(to: card, insets: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14))
            card.accessibilityLabel = "\(line.localizedName), \(count)"
            let lineId = line.id
            card.addAction(UIAction { [weak self] _ in
                Haptics.tap()
                self?.navigationController?.pushViewController(LineDetailVC(lineId: lineId), animated: true)
            }, for: .touchUpInside)
            lineCards.addArrangedSubview(card)
        }
    }

    private func makeBanners() -> [BannerItem] {
        [
            BannerItem(imageName: "banner_golghar", chip: L.s("slide.places.chip"), title: L.s("slide.places.title"), subtitle: L.s("slide.places.text"),
                       action: { [weak self] in self?.openExplore(.tourist) }),
            BannerItem(imageName: "place_parking", chip: L.s("slide.parking.chip"), title: L.s("slide.parking.title"), subtitle: L.s("slide.parking.text"),
                       action: { [weak self] in self?.openExplore(.parking) }),
            BannerItem(imageName: "place_food", chip: L.s("slide.food.chip"), title: L.s("slide.food.title"), subtitle: L.s("slide.food.text"),
                       action: { [weak self] in self?.openExplore(.food) }),
            BannerItem(imageName: "place_shopping", chip: L.s("slide.shop.chip"), title: L.s("slide.shop.title"), subtitle: L.s("slide.shop.text"),
                       action: { [weak self] in self?.openExplore(.shopping) }),
            BannerItem(imageName: "banner_launch", chip: L.s("slide.metro.chip"), title: L.s("slide.metro.title"), subtitle: L.s("slide.metro.text"),
                       action: { [weak self] in self?.tabs?.selectTab(.map) })
        ]
    }

    // MARK: Actions

    private func openExplore(_ category: PlaceCategory) {
        tabs?.selectTab(.explore)
        tabs?.root(of: .explore, as: ExploreVC.self)?.show(category: category)
    }

    private func greetingText() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour < 12 ? L.s("home.morning") : hour < 17 ? L.s("home.afternoon") : L.s("home.evening")
    }

    private func showNearest() {
        Task { @MainActor in
            do {
                let location = try await LocationService.shared.currentLocation()
                guard let nearest = repository.nearestStation(to: location) else { return }
                let station = nearest.station
                let alert = UIAlertController(title: L.s("map.nearest"),
                                              message: "\(station.localizedName)\n\(L.f("map.away", DistanceFormatter.text(meters: nearest.distance))) · \(station.status.localizedText)",
                                              preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: L.s("map.fromHere"), style: .default) { [weak self] _ in
                    AppRouter.openPlanner(from: station, on: self?.navigationController)
                })
                alert.addAction(UIAlertAction(title: L.s("stations.showOnMap"), style: .default) { [weak self] _ in
                    AppRouter.openMap(focus: station, on: self?.navigationController)
                })
                alert.addAction(UIAlertAction(title: L.s("common.close"), style: .cancel))
                present(alert, animated: true)
            } catch {
                showError(error)
            }
        }
    }
}
