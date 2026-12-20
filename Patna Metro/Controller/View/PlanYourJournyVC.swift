//
//  PlanYourJournyVC.swift
//  Patna Metro
//
//  Journey planner (built in code; the old storyboard scene is no longer used).
//  From/To card with swap, nearest station, pick on map, recent searches, popular stations.
//  "Find route" opens RouteResultVC.
//

import UIKit

final class PlanYourJournyVC: UIViewController {

    /// Set before pushing to pre-fill.
    var preselectedFrom: MetroStation?
    var preselectedTo: MetroStation?

    private let repository = StationRepository.shared
    private var fromStation: MetroStation? { didSet { updateFields() } }
    private var toStation: MetroStation? { didSet { updateFields() } }

    private let fromValue = UILabel(font: Theme.font(17, .semibold))
    private let toValue = UILabel(font: Theme.font(17, .semibold))
    private let recentCard = UIStackView(spacing: 0)
    private let recentSection = UIStackView(spacing: 10)
    private var headerTopConstraint: NSLayoutConstraint?
    private let scroll = ButtonFriendlyScrollView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        buildLayout()
        fromStation = preselectedFrom
        toStation = preselectedTo
        NotificationCenter.default.addObserver(self, selector: #selector(stationsUpdated), name: .stationsDidUpdate, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        reloadRecents()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        headerTopConstraint?.constant = view.safeAreaInsets.top + 8   // space for the status bar / notch
        // Keep the last items above the tab bar.
        scroll.contentInset.bottom = view.safeAreaInsets.bottom
        scroll.verticalScrollIndicatorInsets.bottom = view.safeAreaInsets.bottom
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    deinit { NotificationCenter.default.removeObserver(self) }

    // MARK: Layout

    private func buildLayout() {
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.alwaysBounceVertical = true          // feels scrollable even when content is short
        scroll.keyboardDismissMode = .onDrag
        view.addSubview(scroll)
        scroll.pinEdges(to: view)
        let page = UIView()
        scroll.addSubview(page)
        page.pinEdges(to: scroll)
        page.widthAnchor.constraint(equalTo: scroll.widthAnchor).isActive = true

        // Header
        let header = NavyHeaderView()
        page.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false
        page.addOverscrollFill(above: header)   // navy (not white) when pulled down
        var items: [UIView] = []
        if (navigationController?.viewControllers.count ?? 1) > 1 {
            let back = PMButton.circle("chevron.left", tint: .white, background: UIColor.white.withAlphaComponent(0.1), label: "Back")
            back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)
            items.append(back)
        }
        let title = UILabel(L.s("plan.title"), font: Theme.font(22, .bold, rounded: true), color: .white, lines: 2)
        title.accessibilityTraits = .header
        items += [title, UIView(), PMButton.languageToggle(onDark: true)]
        let topRow = UIStackView(items, axis: .horizontal, spacing: 8, alignment: .center)
        header.addSubview(topRow)
        topRow.translatesAutoresizingMaskIntoConstraints = false

        // From / To card
        let card = makeFromToCard()
        page.addSubview(card)

        // Chips
        let nearest = PMButton.chip(L.s("plan.nearest"), icon: "location", iconColor: Theme.blueLine)
        nearest.addAction(UIAction { [weak self] _ in self?.useNearest() }, for: .touchUpInside)
        let pickMap = PMButton.chip(L.s("plan.pickMap"), icon: "map", iconColor: UIColor(hex: "#B3261E"))
        pickMap.addAction(UIAction { [weak self] _ in self?.pickOnMap() }, for: .touchUpInside)
        let chips = UIStackView([nearest, pickMap, UIView()], axis: .horizontal, spacing: 8)

        let find = PMButton.primary(L.s("plan.find"))
        find.addAction(UIAction { [weak self] _ in self?.findRoute() }, for: .touchUpInside)

        recentCard.applyCardStyle()
        recentSection.addArrangedSubview(SectionHeader(L.s("plan.recent")))
        recentSection.addArrangedSubview(recentCard)

        let popular = UIStackView([SectionHeader(L.s("plan.popular")), makePopularChips()], spacing: 10)

        let content = UIStackView([chips, find, recentSection, popular], spacing: 20)
        content.setCustomSpacing(16, after: chips)
        page.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false

        // Pin to `page` (not the screen) so the header scrolls with the content.
        let headerTop = topRow.topAnchor.constraint(equalTo: page.topAnchor, constant: 8)
        headerTopConstraint = headerTop

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: page.topAnchor),
            header.leadingAnchor.constraint(equalTo: page.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: page.trailingAnchor),
            headerTop,
            topRow.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            topRow.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            header.bottomAnchor.constraint(equalTo: topRow.bottomAnchor, constant: 72),

            card.topAnchor.constraint(equalTo: header.bottomAnchor, constant: -52),
            card.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 20),
            card.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -20),

            content.topAnchor.constraint(equalTo: card.bottomAnchor, constant: 14),
            content.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -20),
            content.bottomAnchor.constraint(equalTo: page.bottomAnchor, constant: -32)
        ])
    }

    private func makeFromToCard() -> UIView {
        let card = UIView()
        card.applyCardStyle(radius: 22, border: false)
        card.applyShadow()
        card.translatesAutoresizingMaskIntoConstraints = false

        let fromRow = makeFieldRow(title: L.s("plan.from"), value: fromValue, icon: "circle.circle", color: Theme.blueLine) { [weak self] in
            guard let self else { return }
            StationPickerVC.present(from: self, title: L.s("plan.from"), excluding: self.toStation?.id) { self.fromStation = $0 }
        }
        let toRow = makeFieldRow(title: L.s("plan.to"), value: toValue, icon: "mappin.circle.fill", color: Theme.redLine) { [weak self] in
            guard let self else { return }
            StationPickerVC.present(from: self, title: L.s("plan.to"), excluding: self.fromStation?.id) { self.toStation = $0 }
        }
        let divider = UIView()
        divider.backgroundColor = Theme.divider
        divider.setSize(height: 1)
        let rows = UIStackView([fromRow, divider, toRow], spacing: 0)
        card.addSubview(rows)
        rows.pinEdges(to: card, insets: UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 70))

        let swap = PMButton.circle("arrow.up.arrow.down", tint: Theme.navy, background: .white, label: "Swap")
        swap.layer.borderWidth = 1
        swap.layer.borderColor = Theme.border.cgColor
        swap.layer.cornerRadius = 22
        swap.applyShadow(opacity: 0.1, radius: 6, y: 2)
        swap.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            Haptics.tap()
            (self.fromStation, self.toStation) = (self.toStation, self.fromStation)
        }, for: .touchUpInside)
        card.addSubview(swap)
        swap.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            swap.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            swap.centerYAnchor.constraint(equalTo: divider.centerYAnchor)
        ])
        return card
    }

    private func makeFieldRow(title: String, value: UILabel, icon: String, color: UIColor, tap: @escaping () -> Void) -> UIView {
        let button = UIButton(type: .custom)
        let image = UIImageView(image: UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)))
        image.tintColor = color
        image.setContentHuggingPriority(.required, for: .horizontal)
        value.numberOfLines = 1
        let texts = UIStackView([UILabel(title, font: Theme.font(12, .medium), color: Theme.textSecondary), value], spacing: 2)
        let row = UIStackView([image, texts], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        button.addSubview(row)
        row.pinEdges(to: button, insets: UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0))
        button.addAction(UIAction { _ in tap() }, for: .touchUpInside)
        button.accessibilityLabel = title
        return button
    }

    private func makePopularChips() -> UIView {
        let ids = ["patna_junction", "gandhi_maidan", "pmch", "patna_zoo", "patna_university", "new_isbt"]
        let stations = ids.compactMap { repository.station(id: $0) }
        let rows = UIStackView(spacing: 8, alignment: .leading)
        var current = UIStackView(axis: .horizontal, spacing: 8)
        var width: CGFloat = 0
        let maxWidth: CGFloat = 330   // fits iPhone SE and up
        for station in stations {
            let chip = PMButton.chip(station.localizedName)
            chip.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                Haptics.tap()
                if self.fromStation == nil { self.fromStation = station } else { self.toStation = station }
            }, for: .touchUpInside)
            let w = chip.intrinsicContentSize.width + 8
            if width + w > maxWidth, !current.arrangedSubviews.isEmpty {
                rows.addArrangedSubview(current)
                current = UIStackView(axis: .horizontal, spacing: 8)
                width = 0
            }
            current.addArrangedSubview(chip)
            width += w
        }
        if !current.arrangedSubviews.isEmpty { rows.addArrangedSubview(current) }
        return rows
    }

    // MARK: Data

    private func updateFields() {
        fromValue.text = fromStation?.localizedName ?? L.s("plan.choose")
        fromValue.textColor = fromStation == nil ? Theme.textMuted : Theme.text
        toValue.text = toStation?.localizedName ?? L.s("plan.choose")
        toValue.textColor = toStation == nil ? Theme.textMuted : Theme.text
    }

    private func reloadRecents() {
        recentCard.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let recents = RecentSearchStore.shared.all.prefix(4).compactMap { r -> (MetroStation, MetroStation)? in
            guard let a = repository.station(id: r.fromId), let b = repository.station(id: r.toId) else { return nil }
            return (a, b)
        }
        recentSection.isHidden = recents.isEmpty
        let finder = RouteFinder(repository: repository)
        for (i, pair) in recents.enumerated() {
            if i > 0 {
                let d = UIView(); d.backgroundColor = Theme.divider; d.setSize(height: 1)
                recentCard.addArrangedSubview(d)
            }
            let journey = try? finder.bestJourney(from: pair.0.id, to: pair.1.id)
            var meta = ""
            if let journey {
                meta = "\(journey.minutes) \(L.s("common.min")) · " +
                    (journey.interchanges == 0 ? L.s("common.direct") : "\(journey.interchanges) \(L.s("common.change"))")
            }
            let button = UIButton(type: .custom)
            let icon = IconTile(symbol: "clock.arrow.circlepath", tint: Theme.navy, background: UIColor(hex: "#EEF2FA"), size: 36, radius: 12, pointSize: 15)
            let texts = UIStackView([UILabel("\(pair.0.localizedName) → \(pair.1.localizedName)", font: Theme.font(15, .semibold), lines: 2),
                                     UILabel(meta, font: Theme.font(13), color: Theme.textSecondary)], spacing: 2)
            let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
            chevron.tintColor = Theme.textMuted
            chevron.setContentHuggingPriority(.required, for: .horizontal)
            let row = UIStackView([icon, texts, chevron], axis: .horizontal, spacing: 12, alignment: .center)
            row.isUserInteractionEnabled = false
            button.addSubview(row)
            row.pinEdges(to: button, insets: UIEdgeInsets(top: 12, left: 14, bottom: 12, right: 14))
            button.accessibilityLabel = "\(pair.0.localizedName) → \(pair.1.localizedName)"
            button.addAction(UIAction { [weak self] _ in
                self?.fromStation = pair.0
                self?.toStation = pair.1
                self?.findRoute()
            }, for: .touchUpInside)
            recentCard.addArrangedSubview(button)
        }
    }

    @objc private func stationsUpdated() {
        if let id = fromStation?.id { fromStation = repository.station(id: id) }
        if let id = toStation?.id { toStation = repository.station(id: id) }
    }

    // MARK: Actions

    private func findRoute() {
        guard let from = fromStation else { return showAlert(message: L.s("plan.needFrom")) }
        guard let to = toStation else { return showAlert(message: L.s("plan.needTo")) }
        do {
            _ = try RouteFinder(repository: repository).bestJourney(from: from.id, to: to.id)   // validate first
            RecentSearchStore.shared.add(fromId: from.id, toId: to.id)
            Haptics.success()
            navigationController?.pushViewController(RouteResultVC(fromId: from.id, toId: to.id), animated: true)
        } catch {
            showError(error)
        }
    }

    private func useNearest() {
        Task { @MainActor in
            do {
                let location = try await LocationService.shared.currentLocation()
                guard let nearest = repository.nearestStation(to: location) else { return }
                fromStation = nearest.station
                if nearest.distance > 5_000 {
                    showAlert(message: L.f("plan.far", nearest.station.localizedName, DistanceFormatter.text(meters: nearest.distance)))
                }
            } catch {
                showError(error)
            }
        }
    }

    private func pickOnMap() {
        let map = MetroMapVC()
        map.onPick = { [weak self, weak map] station in
            if self?.fromStation == nil { self?.fromStation = station } else { self?.toStation = station }
            map?.navigationController?.popViewController(animated: true)
        }
        navigationController?.pushViewController(map, animated: true)
    }
}

// MARK: - Scroll view that still scrolls when the drag starts on a button

/// A normal UIScrollView will NOT scroll if your finger starts on a UIButton/UIControl.
/// This screen is mostly buttons (From/To rows, chips, recent rows), so we allow it.
final class ButtonFriendlyScrollView: UIScrollView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        delaysContentTouches = false
        canCancelContentTouches = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        delaysContentTouches = false
        canCancelContentTouches = true
    }

    override func touchesShouldCancel(in view: UIView) -> Bool {
        if view is UIControl { return true }
        return super.touchesShouldCancel(in: view)
    }
}
