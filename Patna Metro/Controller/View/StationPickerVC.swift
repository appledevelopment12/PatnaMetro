//
//  StationPickerVC.swift
//  Patna Metro
//
//  Searchable station list shown when tapping From / To.
//  Search works in English, Hindi and with aliases ("ISBT", "Patna Station").
//

import UIKit

final class StationPickerVC: UITableViewController, UISearchResultsUpdating {

    var onPick: ((MetroStation) -> Void)?
    var excludedId: String?

    private let repository = StationRepository.shared
    private let searchController = UISearchController(searchResultsController: nil)
    private var results: [MetroStation] = []

    init(title: String) {
        super.init(style: .insetGrouped)
        self.title = title
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.backgroundColor = Theme.background
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })

        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = L.s("picker.search")
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        update(query: "")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        searchController.searchBar.becomeFirstResponder()
    }

    func updateSearchResults(for searchController: UISearchController) {
        update(query: searchController.searchBar.text ?? "")
    }

    private func update(query: String) {
        results = repository.search(query).filter { $0.id != excludedId }
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { max(results.count, 1) }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = UIListContentConfiguration.subtitleCell()
        guard !results.isEmpty else {
            content.text = L.s("picker.none")
            content.textProperties.color = Theme.textSecondary
            cell.contentConfiguration = content
            cell.selectionStyle = .none
            return cell
        }
        let station = results[indexPath.row]
        content.text = station.localizedName
        content.textProperties.font = Theme.font(16, .semibold)
        let lines = station.lineIds.compactMap { repository.line(id: $0)?.localizedName }.joined(separator: " + ")
        content.secondaryText = [station.secondaryName, lines, station.status.isOpen ? nil : station.status.localizedText]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        content.secondaryTextProperties.color = Theme.textSecondary
        content.image = UIImage(systemName: station.isInterchange ? "arrow.triangle.swap" : "circle.fill")
        content.imageProperties.tintColor = station.isInterchange ? Theme.navy : Theme.lineColor(station.lineIds.first ?? "")
        content.imageProperties.maximumSize = CGSize(width: 16, height: 16)
        cell.contentConfiguration = content
        cell.selectionStyle = .default
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard results.indices.contains(indexPath.row) else { return }
        Haptics.tap()
        let station = results[indexPath.row]
        dismiss(animated: true) { [onPick] in onPick?(station) }
    }

    /// Present wrapped in a navigation controller.
    static func present(from host: UIViewController, title: String, excluding: String?, onPick: @escaping (MetroStation) -> Void) {
        let picker = StationPickerVC(title: title)
        picker.excludedId = excluding
        picker.onPick = onPick
        let nav = UINavigationController(rootViewController: picker)
        nav.navigationBar.tintColor = Theme.navy
        host.present(nav, animated: true)
    }
}
