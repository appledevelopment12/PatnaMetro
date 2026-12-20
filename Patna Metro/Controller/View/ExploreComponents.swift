//
//  ExploreComponents.swift
//  Patna Metro
//
//  Reusable views for Explore Patna: horizontal place cards, list rows, chips.
//

import UIKit
import MapKit

/// Small "● Gandhi Maidan · 0.5 km" metro chip.
final class MetroChip: UIView {
    init(text: String, color: UIColor) {
        super.init(frame: .zero)
        backgroundColor = UIColor(hex: "#EEF2FA")
        layer.cornerRadius = 8
        let dot = UIView()
        dot.backgroundColor = color
        dot.layer.cornerRadius = 4
        dot.setSize(width: 8, height: 8)
        let label = UILabel(text, font: Theme.font(12, .semibold))
        let row = UIStackView([dot, label], axis: .horizontal, spacing: 5, alignment: .center)
        addSubview(row)
        row.pinEdges(to: self, insets: UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8))
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Chip for a place's nearest station (or "Many places").
    @MainActor
    static func forPlace(_ place: Place) -> MetroChip {
        guard let info = PlaceRepository.shared.nearestStation(to: place) else {
            return MetroChip(text: L.s("explore.manyPlaces"), color: Theme.textMuted)
        }
        let color = info.station.isInterchange ? Theme.navy : Theme.lineColor(info.station.lineIds.first ?? "")
        return MetroChip(text: "\(info.station.localizedName) · ~\(info.distanceText)", color: color)
    }
}

/// Vertical card used in horizontal rows on Home (photo on top).
final class PlaceCardButton: UIButton {
    init(place: Place, width: CGFloat = 168) {
        super.init(frame: .zero)
        applyCardStyle(radius: 18)
        clipsToBounds = true
        let image = UIImageView()
        image.contentMode = .scaleAspectFill
        image.clipsToBounds = true
        image.setSize(height: 104)
        ImageLoader.load(into: image, asset: place.image, url: place.remoteImageURL)

        let name = UILabel(place.localizedName, font: Theme.font(15, .semibold), lines: 2)
        let kind = UILabel(place.localizedKind, font: Theme.font(12), color: Theme.textSecondary)
        let chipRow = UIStackView([MetroChip.forPlace(place), UIView()], axis: .horizontal)
        let texts = UIStackView([name, kind, chipRow], spacing: 4)
        texts.isLayoutMarginsRelativeArrangement = true
        texts.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 12, right: 12)
        let stack = UIStackView([image, texts, UIView()], spacing: 0)
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.pinEdges(to: self)
        setSize(width: width)
        accessibilityLabel = "\(place.localizedName), \(place.localizedKind)"
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// Horizontally scrolling row of views.
final class HorizontalRow: UIScrollView {
    let stack = UIStackView(axis: .horizontal, spacing: 12, alignment: .fill)

    init(inset: CGFloat = 20) {
        super.init(frame: .zero)
        showsHorizontalScrollIndicator = false
        alwaysBounceHorizontal = true
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor, constant: inset),
            stack.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor, constant: -inset),
            stack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setItems(_ views: [UIView]) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        views.forEach { stack.addArrangedSubview($0) }
    }
}

/// List row: photo left, name, alt name, timing, metro chip.
final class PlaceListCell: UITableViewCell {
    static let id = "PlaceListCell"

    private let card = UIView()
    private let photo = UIImageView()
    private let nameLabel = UILabel(font: Theme.font(16, .semibold), lines: 2)
    private let altLabel = UILabel(font: Theme.font(12), color: Theme.textSecondary)
    private let timeLabel = UILabel(font: Theme.font(12), color: UIColor(hex: "#33405C"))
    private let chipHolder = UIStackView(axis: .horizontal)

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        card.applyCardStyle(radius: 18)
        contentView.addSubview(card)
        card.pinEdges(to: contentView, insets: UIEdgeInsets(top: 6, left: 20, bottom: 6, right: 20))

        photo.contentMode = .scaleAspectFill
        photo.clipsToBounds = true
        photo.layer.cornerRadius = 14
        photo.setSize(width: 92, height: 92)

        let clock = UIImageView(image: UIImage(systemName: "clock", withConfiguration: UIImage.SymbolConfiguration(pointSize: 11)))
        clock.tintColor = Theme.textSecondary
        clock.setContentHuggingPriority(.required, for: .horizontal)
        let timeRow = UIStackView([clock, timeLabel], axis: .horizontal, spacing: 5, alignment: .center)
        let texts = UIStackView([nameLabel, altLabel, timeRow, chipHolder], spacing: 3, alignment: .leading)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = Theme.textMuted
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView([photo, texts, chevron], axis: .horizontal, spacing: 12, alignment: .center)
        card.addSubview(row)
        row.pinEdges(to: card, insets: UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 12))
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(_ place: Place) {
        ImageLoader.load(into: photo, asset: place.image, url: place.remoteImageURL)
        nameLabel.text = place.localizedName
        altLabel.text = place.secondaryName
        altLabel.isHidden = place.secondaryName.isEmpty
        timeLabel.text = place.localizedTimings ?? place.localizedKind
        chipHolder.arrangedSubviews.forEach { $0.removeFromSuperview() }
        chipHolder.addArrangedSubview(MetroChip.forPlace(place))
        accessibilityLabel = [place.localizedName, place.localizedTimings].compactMap { $0 }.joined(separator: ", ")
        accessibilityTraits = .button
    }
}

/// Opens Apple Maps for a place (pin, or search when it has no fixed location).
@MainActor
enum MapsLauncher {
    static func open(_ place: Place) {
        if let coordinate = place.coordinate {
            let item = MKMapItemFactory.item(coordinate: coordinate, name: place.name)
            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
        } else {
            search(place.searchQuery ?? place.name)
        }
    }

    static func search(_ query: String) {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        if let url = URL(string: "http://maps.apple.com/?q=\(q)&near=25.61,85.14") {
            UIApplication.shared.open(url)
        }
    }
}

enum MKMapItemFactory {
    static func item(coordinate: CLLocationCoordinate2D, name: String) -> MKMapItem {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = name
        return item
    }
}
