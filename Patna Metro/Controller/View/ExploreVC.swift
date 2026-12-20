//
//  ExploreVC.swift
//  Patna Metro
//
//  Explore Patna list: category chips (Places / Food / Shopping / Parking), search,
//  place rows with photo, timing and nearest metro. Parking shows "Find parking near me".
//

import UIKit

final class ExploreVC: UITableViewController, UISearchBarDelegate {

    private let repository = PlaceRepository.shared
    private var category: PlaceCategory = .tourist
    private var rows: [Place] = []

    private let headerContainer = UIView()
    private let searchBar = UISearchBar()
    private let chipStack = UIStackView(axis: .horizontal, spacing: 8)
    private let countLabel = UILabel(font: Theme.font(13), color: Theme.textSecondary)
    private let parkingButton = UIButton(type: .custom)
    private var headerTopConstraint: NSLayoutConstraint?

    init(category: PlaceCategory = .tourist) {
        self.category = category
        super.init(style: .plain)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Switch category from outside (e.g. Home banner).
    func show(category: PlaceCategory) {
        self.category = category
        guard isViewLoaded else { return }
        searchBar.text = ""
        renderChips()
        reload()
        tableView.setContentOffset(.zero, animated: false)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("explore.title")
        view.backgroundColor = Theme.background
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.keyboardDismissMode = .onDrag
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.register(PlaceListCell.self, forCellReuseIdentifier: PlaceListCell.id)

        let fill = UIView(frame: CGRect(x: 0, y: -2000, width: view.bounds.width, height: 2000))
        fill.backgroundColor = Theme.navy
        fill.autoresizingMask = [.flexibleWidth]
        tableView.insertSubview(fill, at: 0)

        buildHeader()
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .placesDidUpdate, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .stationsDidUpdate, object: nil)
        renderChips()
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
        let header = NavyHeaderView()
        headerContainer.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false

        var topItems: [UIView] = []
        if (navigationController?.viewControllers.count ?? 1) > 1 {
            let back = PMButton.circle("chevron.left", tint: .white, background: UIColor.white.withAlphaComponent(0.1), label: "Back")
            back.addAction(UIAction { [weak self] _ in self?.navigationController?.popViewController(animated: true) }, for: .touchUpInside)
            topItems.append(back)
        }
        let title = UILabel(L.s("explore.title"), font: Theme.font(26, .bold, rounded: true), color: .white)
        title.accessibilityTraits = .header
        topItems += [title, UIView(), PMButton.languageToggle(onDark: true)]
        let topRow = UIStackView(topItems, axis: .horizontal, spacing: 8, alignment: .center)

        searchBar.placeholder = L.s("explore.search")
        searchBar.searchBarStyle = .minimal
        searchBar.delegate = self
        searchBar.searchTextField.backgroundColor = .white
        searchBar.searchTextField.textColor = Theme.navy
        searchBar.searchTextField.font = Theme.font(15)

        let chipScroll = HorizontalRow(inset: 0)
        chipScroll.stack.spacing = 8
        chipScroll.heightAnchor.constraint(equalToConstant: 40).isActive = true
        chipScrollRef = chipScroll

        let stack = UIStackView([topRow, searchBar, chipScroll], spacing: 10)
        header.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        // Parking button + count below the navy header
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.blueLine
        config.baseForegroundColor = .white
        config.cornerStyle = .large
        config.image = UIImage(systemName: "parkingsign.circle.fill")
        config.imagePadding = 10
        config.title = L.s("explore.parkNear")
        config.subtitle = L.s("explore.parkNear.sub")
        config.titleAlignment = .leading
        parkingButton.configuration = config
        parkingButton.contentHorizontalAlignment = .leading
        parkingButton.addAction(UIAction { _ in MapsLauncher.search("parking") }, for: .touchUpInside)
        let below = UIStackView([parkingButton, countLabel], spacing: 12)
        headerContainer.addSubview(below)
        below.translatesAutoresizingMaskIntoConstraints = false

        let top = stack.topAnchor.constraint(equalTo: header.topAnchor, constant: 8)
        headerTopConstraint = top
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: headerContainer.topAnchor),
            header.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
            top,
            stack.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -18),
            below.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 16),
            below.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor, constant: 20),
            below.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor, constant: -20),
            below.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -6),
            parkingButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 56)
        ])
        tableView.tableHeaderView = headerContainer
    }

    private weak var chipScrollRef: HorizontalRow?

    private func renderChips() {
        let chips: [UIView] = PlaceCategory.allCases.map { cat in
            let selected = cat == category
            var config = UIButton.Configuration.filled()
            config.baseBackgroundColor = selected ? Theme.accent : .clear
            config.baseForegroundColor = selected ? Theme.navy : .white
            config.cornerStyle = .capsule
            config.image = UIImage(systemName: cat.symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold))
            config.imagePadding = 6
            config.attributedTitle = AttributedString(L.s(cat.titleKey), attributes: AttributeContainer([.font: Theme.font(14, .semibold)]))
            config.background.strokeColor = selected ? .clear : UIColor.white.withAlphaComponent(0.35)
            config.background.strokeWidth = 1
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
                Haptics.tap()
                self?.show(category: cat)
            })
            button.accessibilityTraits = selected ? [.button, .selected] : [.button]
            return button
        }
        chipScrollRef?.setItems(chips)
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
        rows = repository.search(searchBar.text ?? "", in: category)
        countLabel.text = rows.isEmpty ? L.s("explore.empty") : L.f("explore.count", rows.count)
        parkingButton.isHidden = category != .parking
        tableView.reloadData()
        sizeHeader()
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { searchBar.resignFirstResponder() }

    // MARK: Table

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PlaceListCell.id, for: indexPath) as! PlaceListCell
        cell.configure(rows[indexPath.row])
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        Haptics.tap()
        navigationController?.pushViewController(PlaceDetailVC(placeId: rows[indexPath.row].id), animated: true)
    }
}
