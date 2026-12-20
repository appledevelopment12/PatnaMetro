//
//  LineDetailVC.swift
//  Patna Metro
//
//  One metro line: coloured header with Blue/Red switch and stats,
//  then every station on a rail with Open / Coming soon and "Nearby: Golghar" tags.
//

import UIKit

final class LineDetailVC: UITableViewController {

    private var lineId: String
    private let repository = StationRepository.shared
    private var rows: [MetroStation] = []
    private let headerContainer = UIView()
    private let header = NavyHeaderView()
    private let titleLabel = UILabel(font: Theme.font(28, .bold, rounded: true), color: .white)
    private let routeLabel = UILabel(font: Theme.font(15), color: UIColor.white.withAlphaComponent(0.9), lines: 2)
    private let statsStack = UIStackView(axis: .horizontal, spacing: 8, distribution: .fillEqually)
    private let segmented = UISegmentedControl()
    private let fill = UIView()
    private var headerTopConstraint: NSLayoutConstraint?

    init(lineId: String) {
        self.lineId = lineId
        super.init(style: .plain)
        hidesBottomBarWhenPushed = true
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private var lines: [MetroLine] { repository.lines.sorted { $0.id < $1.id } }
    private var line: MetroLine? { repository.line(id: lineId) }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.register(LineStationCell.self, forCellReuseIdentifier: LineStationCell.id)

        fill.frame = CGRect(x: 0, y: -2000, width: view.bounds.width, height: 2000)
        fill.autoresizingMask = [.flexibleWidth]
        tableView.insertSubview(fill, at: 0)

        buildHeader()
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .stationsDidUpdate, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .placesDidUpdate, object: nil)
        reload()
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        headerTopConstraint?.constant = view.safeAreaInsets.top + 8
        tableView.contentInset.bottom = view.safeAreaInsets.bottom + 16
        sizeHeader()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        sizeHeader()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: Header

    private func buildHeader() {
        headerContainer.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false

        let back = PMButton.circle("chevron.left", tint: .white, background: UIColor.white.withAlphaComponent(0.16), label: "Back")
        back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)

        for (i, line) in lines.enumerated() {
            segmented.insertSegment(withTitle: line.localizedName, at: i, animated: false)
        }
        segmented.selectedSegmentIndex = lines.firstIndex { $0.id == lineId } ?? 0
        segmented.backgroundColor = UIColor.white.withAlphaComponent(0.16)
        segmented.selectedSegmentTintColor = .white
        segmented.setTitleTextAttributes([.font: Theme.font(14, .semibold), .foregroundColor: UIColor.white], for: .normal)
        segmented.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            Haptics.tap()
            self.lineId = self.lines[self.segmented.selectedSegmentIndex].id
            self.reload()
        }, for: .valueChanged)
        segmented.setSize(height: 36)

        let topRow = UIStackView([back, segmented, PMButton.languageToggle(onDark: true)], axis: .horizontal, spacing: 8, alignment: .center)
        titleLabel.accessibilityTraits = .header
        let stack = UIStackView([topRow, UIStackView([titleLabel, routeLabel], spacing: 4), statsStack], spacing: 18)
        header.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let top = stack.topAnchor.constraint(equalTo: header.topAnchor, constant: 8)
        headerTopConstraint = top
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: headerContainer.topAnchor),
            header.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
            header.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -16),
            top,
            stack.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -20)
        ])
        tableView.tableHeaderView = headerContainer
    }

    private func sizeHeader() {
        let width = tableView.bounds.width
        guard width > 0 else { return }
        let size = headerContainer.systemLayoutSizeFitting(CGSize(width: width, height: 0),
                                                           withHorizontalFittingPriority: .required,
                                                           verticalFittingPriority: .fittingSizeLevel)
        if headerContainer.frame.size != CGSize(width: width, height: size.height) {
            headerContainer.frame = CGRect(x: 0, y: 0, width: width, height: size.height)
            tableView.tableHeaderView = headerContainer
        }
    }

    // MARK: Data

    @objc private func reload() {
        guard let line else { return }
        rows = repository.stations(onLine: line.id)
        let color = line.color
        header.backgroundColor = color
        fill.backgroundColor = color
        segmented.setTitleTextAttributes([.font: Theme.font(14, .semibold), .foregroundColor: color], for: .selected)
        titleLabel.text = line.localizedName
        routeLabel.text = "\(rows.first?.localizedName ?? "") ↔ \(rows.last?.localizedName ?? "")"

        statsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let stats = [("\(rows.count)", L.s("line.stations")),
                     ("\(rows.filter(\.status.isOpen).count)", L.s("line.openNow")),
                     ("\(rows.filter(\.isInterchange).count)", L.s("line.interchanges"))]
        for stat in stats {
            let box = UIStackView([UILabel(stat.0, font: Theme.font(22, .bold, rounded: true), color: .white),
                                   UILabel(stat.1, font: Theme.font(12), color: UIColor.white.withAlphaComponent(0.9))], spacing: 0)
            box.backgroundColor = UIColor.white.withAlphaComponent(0.14)
            box.layer.cornerRadius = 14
            box.isLayoutMarginsRelativeArrangement = true
            box.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
            box.isAccessibilityElement = true
            box.accessibilityLabel = "\(stat.0) \(stat.1)"
            statsStack.addArrangedSubview(box)
        }
        tableView.reloadData()
        sizeHeader()
    }

    // MARK: Table

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LineStationCell.id, for: indexPath) as! LineStationCell
        let station = rows[indexPath.row]
        let nearby = PlaceRepository.shared.attractions(near: station).map(\.localizedName)
        cell.configure(station, color: line?.color ?? Theme.navy,
                       isFirst: indexPath.row == 0, isLast: indexPath.row == rows.count - 1,
                       nearby: nearby.isEmpty ? nil : L.f("line.nearby", nearby.prefix(2).joined(separator: " · ")))
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let station = rows[indexPath.row]
        let sheet = UIAlertController(title: station.localizedName, message: station.status.localizedText, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: L.s("map.fromHere"), style: .default) { [weak self] _ in
            AppRouter.openPlanner(from: station, on: self?.navigationController)
        })
        sheet.addAction(UIAlertAction(title: L.s("map.toHere"), style: .default) { [weak self] _ in
            AppRouter.openPlanner(to: station, on: self?.navigationController)
        })
        sheet.addAction(UIAlertAction(title: L.s("stations.showOnMap"), style: .default) { [weak self] _ in
            AppRouter.openMap(focus: station, on: self?.navigationController)
        })
        sheet.addAction(UIAlertAction(title: L.s("common.cancel"), style: .cancel))
        let cell = tableView.cellForRow(at: indexPath)
        sheet.popoverPresentationController?.sourceView = (cell as UIView?) ?? tableView
        sheet.popoverPresentationController?.sourceRect = cell?.bounds ?? .zero
        present(sheet, animated: true)
    }
}

// MARK: - Station row on the line rail

private final class LineStationCell: UITableViewCell {
    static let id = "LineStationCell"

    private let card = UIView()
    private let railTop = UIView()
    private let railBottom = UIView()
    private let dot = UIView()
    private let nameLabel = UILabel(font: Theme.font(15, .semibold))
    private let altLabel = UILabel(font: Theme.font(12), color: Theme.textSecondary)
    private let nearbyLabel = BadgeLabel("", color: UIColor(hex: "#8A5A0E"), background: UIColor(hex: "#FDF1DF"))
    private let badges = UIStackView(axis: .horizontal, spacing: 6, alignment: .center)
    private var dotSize: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        card.backgroundColor = .white
        contentView.addSubview(card)
        card.pinEdges(to: contentView, insets: UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20))
        [railTop, railBottom, dot].forEach { card.addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        dot.layer.borderWidth = 3
        nearbyLabel.numberOfLines = 2

        let texts = UIStackView([nameLabel, altLabel, nearbyLabel], spacing: 3, alignment: .leading)
        let row = UIStackView([texts, UIView(), badges], axis: .horizontal, spacing: 8, alignment: .center)
        card.addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false
        dotSize = dot.widthAnchor.constraint(equalToConstant: 12)
        NSLayoutConstraint.activate([
            dot.centerXAnchor.constraint(equalTo: card.leadingAnchor, constant: 26),
            dot.centerYAnchor.constraint(equalTo: nameLabel.centerYAnchor),
            dotSize, dot.heightAnchor.constraint(equalTo: dot.widthAnchor),
            railTop.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            railTop.widthAnchor.constraint(equalToConstant: 4),
            railTop.topAnchor.constraint(equalTo: card.topAnchor),
            railTop.bottomAnchor.constraint(equalTo: dot.centerYAnchor),
            railBottom.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            railBottom.widthAnchor.constraint(equalToConstant: 4),
            railBottom.topAnchor.constraint(equalTo: dot.centerYAnchor),
            railBottom.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 48),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12)
        ])
        card.bringSubviewToFront(dot)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(_ station: MetroStation, color: UIColor, isFirst: Bool, isLast: Bool, nearby: String?) {
        nameLabel.text = station.localizedName
        altLabel.text = station.secondaryName
        altLabel.isHidden = station.secondaryName.isEmpty
        nearbyLabel.text = nearby
        nearbyLabel.isHidden = nearby == nil
        nearbyLabel.invalidateIntrinsicContentSize()
        railTop.backgroundColor = isFirst ? .clear : color
        railBottom.backgroundColor = isLast ? .clear : color
        let size: CGFloat = station.isInterchange ? 16 : 12
        dotSize.constant = size
        dot.layer.cornerRadius = size / 2
        dot.layer.borderColor = (station.isInterchange ? Theme.navy : color).cgColor
        dot.backgroundColor = station.status.isOpen ? color : .white

        var corners: CACornerMask = []
        if isFirst { corners.formUnion([.layerMinXMinYCorner, .layerMaxXMinYCorner]) }
        if isLast { corners.formUnion([.layerMinXMaxYCorner, .layerMaxXMaxYCorner]) }
        card.layer.cornerRadius = 18
        card.layer.maskedCorners = corners

        badges.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if station.isInterchange {
            badges.addArrangedSubview(BadgeLabel(L.s("stations.interchange"), color: Theme.navy, background: UIColor(hex: "#EEF2FA")))
        }
        badges.addArrangedSubview(station.status.isOpen
            ? BadgeLabel(L.s("stations.open"), color: Theme.green, background: Theme.greenBg)
            : BadgeLabel(L.s("stations.soon"), color: Theme.textSecondary, background: UIColor(hex: "#EEF0F4")))
        accessibilityLabel = [station.localizedName, station.status.localizedText, nearby].compactMap { $0 }.joined(separator: ", ")
        accessibilityTraits = .button
    }
}
