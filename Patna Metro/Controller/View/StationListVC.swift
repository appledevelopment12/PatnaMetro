//
//  StationListVC.swift
//  Patna Metro
//
//  Stations by line (Blue / Red tabs) drawn along a coloured line,
//  with Open / Soon badges, interchange marks, search and pull-to-refresh.
//

import UIKit

final class StationListVC: UITableViewController, UISearchBarDelegate {

    private let repository = StationRepository.shared
    private let searchBar = UISearchBar()
    private let segmented = UISegmentedControl()
    private let summaryLabel = UILabel(font: Theme.font(13), color: UIColor.white.withAlphaComponent(0.75), lines: 2)
    private let headerContainer = UIView()
    private var headerTopConstraint: NSLayoutConstraint?
    private var lineId = "blue"
    private var rows: [MetroStation] = []
    private var isSearching: Bool { !(searchBar.text ?? "").trimmingCharacters(in: .whitespaces).isEmpty }

    init() { super.init(style: .plain) }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("stations.title")
        view.backgroundColor = Theme.background
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.keyboardDismissMode = .onDrag
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.register(StationRailCell.self, forCellReuseIdentifier: StationRailCell.id)

        // Navy above the content, so pulling down never shows white.
        let fill = UIView(frame: CGRect(x: 0, y: -2000, width: view.bounds.width, height: 2000))
        fill.backgroundColor = Theme.navy
        fill.autoresizingMask = [.flexibleWidth]
        tableView.insertSubview(fill, at: 0)

        buildHeader()

        refreshControl = UIRefreshControl()
        refreshControl?.tintColor = .white
        refreshControl?.addAction(UIAction { [weak self] _ in self?.pullToRefresh() }, for: .valueChanged)

        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .stationsDidUpdate, object: nil)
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
        tableView.verticalScrollIndicatorInsets.bottom = view.safeAreaInsets.bottom
        sizeHeader()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        sizeHeader()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: Header

    private func buildHeader() {
        let header = NavyHeaderView()
        headerContainer.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel(L.s("stations.title"), font: Theme.font(28, .bold, rounded: true), color: .white)
        title.accessibilityTraits = .header
        var topItems: [UIView] = []
        if (navigationController?.viewControllers.count ?? 1) > 1 {
            let back = PMButton.circle("chevron.left", tint: .white, background: UIColor.white.withAlphaComponent(0.1), label: "Back")
            back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)
            topItems.append(back)
        }
        topItems += [title, UIView(), PMButton.languageToggle(onDark: true)]
        let topRow = UIStackView(topItems, axis: .horizontal, spacing: 8, alignment: .center)

        searchBar.placeholder = L.s("picker.search")
        searchBar.searchBarStyle = .minimal
        searchBar.delegate = self
        searchBar.searchTextField.backgroundColor = .white
        searchBar.searchTextField.textColor = Theme.navy
        searchBar.searchTextField.font = Theme.font(15)
        searchBar.setContentHuggingPriority(.required, for: .vertical)

        let lines = repository.lines.sorted { $0.id < $1.id }
        for (i, line) in lines.enumerated() {
            segmented.insertSegment(withTitle: line.localizedName, at: i, animated: false)
        }
        segmented.selectedSegmentIndex = 0
        segmented.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        segmented.selectedSegmentTintColor = .white
        segmented.setTitleTextAttributes([.font: Theme.font(15, .semibold), .foregroundColor: UIColor.white], for: .normal)
        segmented.setTitleTextAttributes([.font: Theme.font(15, .semibold), .foregroundColor: Theme.navy], for: .selected)
        segmented.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            Haptics.tap()
            self.lineId = lines[self.segmented.selectedSegmentIndex].id
            self.reload()
        }, for: .valueChanged)
        segmented.setSize(height: 40)

        let stack = UIStackView([topRow, searchBar, segmented, summaryLabel], spacing: 10)
        stack.setCustomSpacing(6, after: topRow)
        stack.setCustomSpacing(14, after: searchBar)
        header.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let top = stack.topAnchor.constraint(equalTo: header.topAnchor, constant: 8)
        headerTopConstraint = top
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: headerContainer.topAnchor),
            header.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
            header.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -16),   // gap before the list
            top,
            stack.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -18)
        ])
        tableView.tableHeaderView = headerContainer
    }

    /// Table header views don't size themselves; work out the height from Auto Layout.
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

    // MARK: Search

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { searchBar.resignFirstResponder() }

    @objc private func reload() {
        if isSearching {
            rows = repository.search(searchBar.text ?? "")
            summaryLabel.text = rows.isEmpty ? L.s("picker.none") : L.f("stations.summary", rows.count, rows.filter(\.status.isOpen).count)
        } else {
            rows = repository.stations(onLine: lineId)
            summaryLabel.text = L.f("stations.summary", rows.count, rows.filter(\.status.isOpen).count) + " · " + repository.source.displayText
        }
        segmented.isEnabled = !isSearching
        segmented.alpha = isSearching ? 0.5 : 1
        tableView.reloadData()
    }

    private func pullToRefresh() {
        Task { @MainActor in
            await repository.refresh()
            refreshControl?.endRefreshing()
            if let error = repository.lastError { showError(error) }
        }
    }

    // MARK: Table

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: StationRailCell.id, for: indexPath) as! StationRailCell
        let station = rows[indexPath.row]
        let color = isSearching ? Theme.lineColor(station.lineIds.first ?? "") : Theme.lineColor(lineId)
        cell.configure(station, color: color,
                       isFirst: isSearching || indexPath.row == 0,
                       isLast: isSearching || indexPath.row == rows.count - 1)
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let station = rows[indexPath.row]
        let cell = tableView.cellForRow(at: indexPath)
        let sheet = UIAlertController(title: station.localizedName, message: "\(station.secondaryName) · \(station.status.localizedText)", preferredStyle: .actionSheet)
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
        sheet.popoverPresentationController?.sourceView = (cell as UIView?) ?? tableView
        sheet.popoverPresentationController?.sourceRect = cell?.bounds ?? .zero
        present(sheet, animated: true)
    }
}

// MARK: - Cell with line rail

private final class StationRailCell: UITableViewCell {
    static let id = "StationRailCell"

    private let card = UIView()
    private let railTop = UIView()
    private let railBottom = UIView()
    private let dot = UIView()
    private let nameLabel = UILabel(font: Theme.font(16, .semibold))
    private let altLabel = UILabel(font: Theme.font(13), color: Theme.textSecondary)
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
        let texts = UIStackView([nameLabel, altLabel], spacing: 1)
        let row = UIStackView([texts, UIView(), badges], axis: .horizontal, spacing: 8, alignment: .center)
        card.addSubview(row)
        row.translatesAutoresizingMaskIntoConstraints = false

        dotSize = dot.widthAnchor.constraint(equalToConstant: 12)
        NSLayoutConstraint.activate([
            dot.centerXAnchor.constraint(equalTo: card.leadingAnchor, constant: 26),
            dot.centerYAnchor.constraint(equalTo: card.centerYAnchor),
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

    func configure(_ station: MetroStation, color: UIColor, isFirst: Bool, isLast: Bool) {
        nameLabel.text = station.localizedName
        altLabel.text = station.secondaryName
        railTop.backgroundColor = isFirst ? .clear : color
        railBottom.backgroundColor = isLast ? .clear : color
        let size: CGFloat = station.isInterchange ? 16 : 12
        dotSize.constant = size
        dot.layer.cornerRadius = size / 2
        dot.layer.borderColor = (station.isInterchange ? Theme.navy : color).cgColor
        dot.backgroundColor = station.status.isOpen ? color : .white

        // Rounded card only at the ends of the list.
        card.layer.cornerRadius = 18
        var corners: CACornerMask = []
        if isFirst { corners.formUnion([.layerMinXMinYCorner, .layerMaxXMinYCorner]) }
        if isLast { corners.formUnion([.layerMinXMaxYCorner, .layerMaxXMaxYCorner]) }
        card.layer.maskedCorners = corners

        badges.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if station.isInterchange {
            badges.addArrangedSubview(BadgeLabel(L.s("stations.interchange"), color: Theme.navy, background: UIColor(hex: "#EEF2FA")))
        }
        badges.addArrangedSubview(BadgeLabel.status(station.status.isOpen))
        accessibilityLabel = "\(station.localizedName), \(station.status.localizedText)" + (station.isInterchange ? ", \(L.s("stations.interchange"))" : "")
        accessibilityTraits = .button
    }
}
