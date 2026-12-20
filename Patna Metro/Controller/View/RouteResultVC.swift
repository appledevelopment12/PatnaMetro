//
//  RouteResultVC.swift
//  Patna Metro
//
//  Route result: option tabs, time/stops/changes/fare, "not open yet" warning,
//  coloured timeline with expandable stations, Show on map & Share.
//

import UIKit

final class RouteResultVC: UIViewController {

    private let fromId: String
    private let toId: String
    private let repository = StationRepository.shared

    private var journeys: [Journey] = []
    private var selected = 0 { didSet { expandedLegs = []; render() } }
    private var expandedLegs: Set<Int> = []

    private let optionStack = UIStackView(axis: .horizontal, spacing: 6, distribution: .fillEqually)
    private let statsStack = UIStackView(axis: .horizontal, distribution: .fillEqually)
    private let warningView = UIView()
    private let warningLabel = UILabel(font: Theme.font(13), color: Theme.warningText, lines: 0)
    private let timeline = UIStackView(spacing: 0)
    private let footnote = UILabel(font: Theme.font(12), color: Theme.textMuted, lines: 0)

    init(fromId: String, toId: String) {
        self.fromId = fromId
        self.toId = toId
        super.init(nibName: nil, bundle: nil)
        hidesBottomBarWhenPushed = true
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        do {
            journeys = try RouteFinder(repository: repository).journeys(from: fromId, to: toId)
        } catch {
            journeys = []
        }
        buildLayout()
        render()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: Layout

    private func buildLayout() {
        let header = UIView()
        header.backgroundColor = Theme.navy
        view.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false

        let back = PMButton.circle("chevron.left", tint: .white, background: UIColor.white.withAlphaComponent(0.1), label: "Back")
        back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)
        let from = repository.station(id: fromId)?.localizedName ?? fromId
        let to = repository.station(id: toId)?.localizedName ?? toId
        let titles = UIStackView([UILabel(L.s("result.yourRoute"), font: Theme.font(13), color: UIColor.white.withAlphaComponent(0.7)),
                                  UILabel("\(from) → \(to)", font: Theme.font(18, .semibold, rounded: true), color: .white, lines: 2)], spacing: 0)
        let topRow = UIStackView([back, titles], axis: .horizontal, spacing: 10, alignment: .center)

        optionStack.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        optionStack.layer.cornerRadius = 14
        optionStack.isLayoutMarginsRelativeArrangement = true
        optionStack.layoutMargins = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
        optionStack.isHidden = journeys.count < 2

        let headerStack = UIStackView([topRow, optionStack], spacing: 16)
        header.addSubview(headerStack)
        headerStack.translatesAutoresizingMaskIntoConstraints = false

        // Bottom bar
        let bottom = UIView()
        bottom.backgroundColor = .white
        bottom.layer.borderColor = Theme.border.cgColor
        bottom.layer.borderWidth = 1
        view.addSubview(bottom)
        bottom.translatesAutoresizingMaskIntoConstraints = false
        let mapButton = PMButton.secondary(L.s("result.map"), icon: "map", filled: false)
        mapButton.addAction(UIAction { [weak self] _ in
            guard let self, self.journeys.indices.contains(self.selected) else { return }
            AppRouter.openMap(journey: self.journeys[self.selected], on: self.navigationController)
        }, for: .touchUpInside)
        let shareButton = PMButton.primary(L.s("result.share"), icon: "square.and.arrow.up")
        shareButton.addAction(UIAction { [weak self, weak shareButton] _ in
            if let shareButton { self?.share(from: shareButton) }
        }, for: .touchUpInside)
        let buttons = UIStackView([mapButton, shareButton], axis: .horizontal, spacing: 10, distribution: .fillEqually)
        bottom.addSubview(buttons)
        buttons.translatesAutoresizingMaskIntoConstraints = false

        // Scroll content
        let scroll = UIScrollView()
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false

        let statsCard = UIView()
        statsCard.applyCardStyle(radius: 20)
        statsCard.addSubview(statsStack)
        statsStack.pinEdges(to: statsCard, insets: UIEdgeInsets(top: 16, left: 8, bottom: 16, right: 8))

        warningView.backgroundColor = Theme.warningBg
        warningView.layer.cornerRadius = 16
        let warnIcon = UIImageView(image: UIImage(systemName: "exclamationmark.triangle"))
        warnIcon.tintColor = Theme.warningIcon
        warnIcon.setContentHuggingPriority(.required, for: .horizontal)
        let warnRow = UIStackView([warnIcon, warningLabel], axis: .horizontal, spacing: 10, alignment: .top)
        warningView.addSubview(warnRow)
        warnRow.pinEdges(to: warningView, insets: UIEdgeInsets(top: 12, left: 14, bottom: 12, right: 14))

        let timelineCard = UIView()
        timelineCard.applyCardStyle(radius: 20)
        timelineCard.addSubview(timeline)
        timeline.pinEdges(to: timelineCard, insets: UIEdgeInsets(top: 18, left: 16, bottom: 6, right: 16))

        let content = UIStackView([statsCard, warningView, timelineCard, footnote], spacing: 14)
        scroll.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.topAnchor),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            headerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            headerStack.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            headerStack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            header.bottomAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 20),

            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: -1),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: 1),
            bottom.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 1),
            buttons.topAnchor.constraint(equalTo: bottom.topAnchor, constant: 14),
            buttons.leadingAnchor.constraint(equalTo: bottom.leadingAnchor, constant: 21),
            buttons.trailingAnchor.constraint(equalTo: bottom.trailingAnchor, constant: -21),
            buttons.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),

            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottom.topAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 16),
            content.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -20),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -20)
        ])
    }

    // MARK: Render

    private func render() {
        guard journeys.indices.contains(selected) else {
            warningView.isHidden = false
            warningLabel.text = L.s("error.noRoute")
            return
        }
        let journey = journeys[selected]

        // Option tabs
        optionStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for i in journeys.indices {
            let title = i == 0 ? L.s("result.fastest") : L.f("result.option", i + 1)
            var config = UIButton.Configuration.filled()
            config.baseBackgroundColor = i == selected ? .white : .clear
            config.baseForegroundColor = i == selected ? Theme.navy : UIColor.white.withAlphaComponent(0.8)
            config.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: Theme.font(15, .semibold)]))
            config.background.cornerRadius = 10
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
                Haptics.tap()
                self?.selected = i
            })
            button.setSize(height: 44)
            button.accessibilityTraits = i == selected ? [.button, .selected] : [.button]
            optionStack.addArrangedSubview(button)
        }

        // Stats
        statsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let stats: [(String, String)] = [
            ("\(journey.minutes)", L.s("common.min")),
            ("\(journey.totalStops)", L.s(journey.totalStops == 1 ? "common.stop" : "common.stops")),
            ("\(journey.interchanges)", L.s(journey.interchanges == 1 ? "common.change" : "common.changes")),
            ("₹\(journey.fare.amount)", L.s(journey.fare.isEstimated ? "common.estFare" : "common.fare"))
        ]
        for stat in stats {
            let v = UIStackView([UILabel(stat.0, font: Theme.font(20, .bold, rounded: true), align: .center),
                                 UILabel(stat.1, font: Theme.font(12), color: Theme.textSecondary, lines: 2, align: .center)], spacing: 2)
            v.isAccessibilityElement = true
            v.accessibilityLabel = "\(stat.0) \(stat.1)"
            statsStack.addArrangedSubview(v)
        }

        // Warning
        let closed = journey.nonOperationalStations
        warningView.isHidden = closed.isEmpty
        if !closed.isEmpty {
            var names = closed.prefix(3).map(\.localizedName).joined(separator: ", ")
            if closed.count > 3 { names += " +\(closed.count - 3)" }
            warningLabel.text = L.f("result.warn", names)
        }

        // Timeline
        timeline.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (i, leg) in journey.legs.enumerated() {
            let title = i == 0 ? leg.from.localizedName : L.f("result.changeAt", leg.from.localizedName)
            let stopsWord = L.s(leg.stops == 1 ? "common.stop" : "common.stops")
            let info = L.f("result.towards", leg.line.localizedName, leg.towards.localizedName) + " · " +
                L.f("result.legInfo", leg.stops, stopsWord, Int(leg.minutes.rounded(.up)))
            let middle = Array(leg.stations.dropFirst().dropLast())
            var toggle: UIButton?
            if !middle.isEmpty {
                let expanded = expandedLegs.contains(i)
                let button = PMButton.chip(expanded ? L.s("result.hideStations") : L.f("result.showStations", middle.count),
                                           icon: expanded ? "chevron.up" : "chevron.down", iconColor: Theme.navy)
                button.addAction(UIAction { [weak self] _ in
                    guard let self else { return }
                    if self.expandedLegs.contains(i) { self.expandedLegs.remove(i) } else { self.expandedLegs.insert(i) }
                    self.render()
                }, for: .touchUpInside)
                toggle = button
            }
            timeline.addArrangedSubview(TimelineRow(kind: .major, color: leg.line.color, railColor: leg.line.color,
                                                    title: title, titleColor: i == 0 ? Theme.text : leg.line.color,
                                                    subtitle: info, accessory: toggle))
            if expandedLegs.contains(i) {
                for station in middle {
                    timeline.addArrangedSubview(TimelineRow(kind: .minor, color: leg.line.color, railColor: leg.line.color,
                                                            title: station.localizedName, titleColor: Theme.text,
                                                            subtitle: station.status.isOpen ? nil : station.status.localizedText, accessory: nil))
                }
            }
        }
        timeline.addArrangedSubview(TimelineRow(kind: .major, color: Theme.navy, railColor: nil,
                                                title: journey.destination.localizedName, titleColor: Theme.text,
                                                subtitle: L.s("result.destination"), accessory: nil))

        var note = L.f("result.distance", journey.distanceKm) + " · " + MetroServiceStatus.localizedStatusText()
        if journey.fare.isEstimated { note += "\n" + L.s("result.estimateNote") }
        footnote.text = note
    }

    private func share(from source: UIView) {
        guard journeys.indices.contains(selected) else { return }
        let j = journeys[selected]
        var text = "\(L.s("app.name")): \(j.origin.localizedName) → \(j.destination.localizedName)\n"
        text += "\(j.minutes) \(L.s("common.min")) · \(j.totalStops) \(L.s("common.stops")) · ₹\(j.fare.amount)\n"
        for (i, leg) in j.legs.enumerated() {
            text += "\(i + 1). " + L.f("result.towards", leg.line.localizedName, leg.towards.localizedName) +
                ": \(leg.from.localizedName) → \(leg.to.localizedName)\n"
        }
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = source
        present(activity, animated: true)
    }
}

// MARK: - Timeline row

private final class TimelineRow: UIView {
    enum Kind { case major, minor }

    init(kind: Kind, color: UIColor, railColor: UIColor?, title: String, titleColor: UIColor, subtitle: String?, accessory: UIView?) {
        super.init(frame: .zero)

        let rail = UIView()
        rail.backgroundColor = railColor ?? .clear
        let node = UIView()
        let nodeSize: CGFloat = kind == .major ? 22 : 10
        node.layer.cornerRadius = nodeSize / 2
        if kind == .major {
            node.backgroundColor = .white
            node.layer.borderWidth = 5
            node.layer.borderColor = color.cgColor
        } else {
            node.backgroundColor = color
        }
        addSubview(rail)
        addSubview(node)

        let titleLabel = UILabel(title, font: kind == .major ? Theme.font(16, .bold) : Theme.font(14), color: titleColor, lines: 0)
        let texts = UIStackView([titleLabel], spacing: 2, alignment: .leading)
        if let subtitle, !subtitle.isEmpty {
            texts.addArrangedSubview(UILabel(subtitle, font: Theme.font(13), color: Theme.textSecondary, lines: 0))
        }
        if let accessory {
            texts.setCustomSpacing(8, after: texts.arrangedSubviews.last!)
            texts.addArrangedSubview(accessory)
        }
        addSubview(texts)

        [rail, node, texts].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        let nodeTop: CGFloat = kind == .major ? 0 : 5
        NSLayoutConstraint.activate([
            node.leadingAnchor.constraint(equalTo: leadingAnchor, constant: (22 - nodeSize) / 2),
            node.topAnchor.constraint(equalTo: topAnchor, constant: nodeTop),
            node.widthAnchor.constraint(equalToConstant: nodeSize),
            node.heightAnchor.constraint(equalToConstant: nodeSize),

            rail.centerXAnchor.constraint(equalTo: leadingAnchor, constant: 11),
            rail.widthAnchor.constraint(equalToConstant: 4),
            rail.topAnchor.constraint(equalTo: topAnchor),
            rail.bottomAnchor.constraint(equalTo: bottomAnchor),

            texts.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 36),
            texts.trailingAnchor.constraint(equalTo: trailingAnchor),
            texts.topAnchor.constraint(equalTo: topAnchor),
            texts.bottomAnchor.constraint(equalTo: bottomAnchor, constant: kind == .major ? -18 : -8)
        ])
        isAccessibilityElement = accessory == nil
        accessibilityLabel = [title, subtitle].compactMap { $0 }.joined(separator: ", ")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
