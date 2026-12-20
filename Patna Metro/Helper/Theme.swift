//
//  Theme.swift
//  Patna Metro
//
//  Colours, fonts and small reusable views for the new UI.
//  Change colours here and the whole app follows.
//

import UIKit

enum Theme {
    // Brand
    static let navy = UIColor(hex: "#0A1F44")
    static let navyLight = UIColor(hex: "#123A7A")
    static let accent = UIColor(hex: "#F2A33A")       // marigold: main buttons
    static let blueLine = UIColor(hex: "#1565C0")
    static let redLine = UIColor(hex: "#E2231A")

    // Surfaces & text
    static let background = UIColor(hex: "#F6F7FB")
    static let card = UIColor.white
    static let border = UIColor(hex: "#E3E7F0")
    static let divider = UIColor(hex: "#EEF2FA")
    static let text = navy
    static let textSecondary = UIColor(hex: "#5B6680")
    static let textMuted = UIColor(hex: "#8A93A8")

    // States
    static let green = UIColor(hex: "#1B7F3B")
    static let greenBg = UIColor(hex: "#E3F6EA")
    static let warningBg = UIColor(hex: "#FFF4E5")
    static let warningText = UIColor(hex: "#6B4A10")
    static let warningIcon = UIColor(hex: "#A86A12")

    /// Rounded system font (looks close to Poppins, supports Hindi). Scales with Dynamic Type.
    static func font(_ size: CGFloat, _ weight: UIFont.Weight = .regular, rounded: Bool = false) -> UIFont {
        var font = UIFont.systemFont(ofSize: size, weight: weight)
        if rounded, let descriptor = font.fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: descriptor, size: size)
        }
        return UIFontMetrics.default.scaledFont(for: font, maximumPointSize: size * 1.4)
    }

    @MainActor
    static func lineColor(_ lineId: String) -> UIColor {
        StationRepository.shared.line(id: lineId)?.color ?? textMuted
    }
}

// MARK: - Factory helpers

extension UILabel {
    convenience init(_ text: String = "", font: UIFont, color: UIColor = Theme.text, lines: Int = 1, align: NSTextAlignment = .natural) {
        self.init()
        self.text = text
        self.font = font
        self.textColor = color
        self.numberOfLines = lines
        self.textAlignment = align
        self.adjustsFontForContentSizeCategory = true
    }
}

extension UIStackView {
    convenience init(_ views: [UIView] = [], axis: NSLayoutConstraint.Axis = .vertical, spacing: CGFloat = 8,
                     alignment: UIStackView.Alignment = .fill, distribution: UIStackView.Distribution = .fill) {
        self.init(arrangedSubviews: views)
        self.axis = axis
        self.spacing = spacing
        self.alignment = alignment
        self.distribution = distribution
    }
}

extension UIView {
    func pinEdges(to other: UIView, insets: UIEdgeInsets = .zero) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: insets.left),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -insets.right),
            topAnchor.constraint(equalTo: other.topAnchor, constant: insets.top),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -insets.bottom)
        ])
    }

    func setSize(width: CGFloat? = nil, height: CGFloat? = nil) {
        translatesAutoresizingMaskIntoConstraints = false
        if let width { widthAnchor.constraint(equalToConstant: width).isActive = true }
        if let height { heightAnchor.constraint(equalToConstant: height).isActive = true }
    }

    func applyCardStyle(radius: CGFloat = 18, border: Bool = true) {
        backgroundColor = Theme.card
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        if border {
            layer.borderWidth = 1
            layer.borderColor = Theme.border.cgColor
        }
    }

    func applyShadow(opacity: Float = 0.12, radius: CGFloat = 14, y: CGFloat = 6) {
        layer.shadowColor = Theme.navy.cgColor
        layer.shadowOpacity = opacity
        layer.shadowRadius = radius
        layer.shadowOffset = CGSize(width: 0, height: y)
    }
}

// MARK: - Buttons

enum PMButton {
    /// Big orange call-to-action.
    static func primary(_ title: String, icon: String? = "arrow.right") -> UIButton {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.accent
        config.baseForegroundColor = Theme.navy
        config.cornerStyle = .large
        config.title = title
        config.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: Theme.font(17, .bold, rounded: true)]))
        if let icon { config.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(weight: .bold)) }
        config.imagePlacement = .trailing
        config.imagePadding = 8
        let button = UIButton(configuration: config)
        button.setSize(height: 56)
        return button
    }

    /// Navy filled or outlined button.
    static func secondary(_ title: String, icon: String? = nil, filled: Bool) -> UIButton {
        var config = filled ? UIButton.Configuration.filled() : UIButton.Configuration.bordered()
        config.baseBackgroundColor = filled ? Theme.navy : .white
        config.baseForegroundColor = filled ? .white : Theme.navy
        config.cornerStyle = .large
        config.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: Theme.font(15, .semibold, rounded: true)]))
        if let icon { config.image = UIImage(systemName: icon); config.imagePadding = 6 }
        if !filled { config.background.strokeColor = Theme.navy; config.background.strokeWidth = 1.5 }
        let button = UIButton(configuration: config)
        button.setSize(height: 50)
        return button
    }

    /// Small rounded chip ("Nearest to me").
    static func chip(_ title: String, icon: String? = nil, iconColor: UIColor = Theme.blueLine, selected: Bool = false) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = selected ? Theme.navy : .white
        config.baseForegroundColor = selected ? .white : Theme.navy
        config.cornerStyle = .capsule
        config.attributedTitle = AttributedString(title, attributes: AttributeContainer([.font: Theme.font(14, .semibold)]))
        config.contentInsets = NSDirectionalEdgeInsets(top: 9, leading: 14, bottom: 9, trailing: 14)
        if let icon {
            config.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))?
                .withTintColor(selected ? .white : iconColor, renderingMode: .alwaysOriginal)
            config.imagePadding = 6
        }
        config.background.strokeColor = selected ? .clear : Theme.border
        config.background.strokeWidth = 1
        let button = UIButton(configuration: config)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 40).isActive = true
        return button
    }

    /// Round icon button (back, bell, swap…).
    static func circle(_ symbol: String, tint: UIColor, background: UIColor, size: CGFloat = 44, label: String) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = background
        config.baseForegroundColor = tint
        config.cornerStyle = .capsule
        config.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold))
        let button = UIButton(configuration: config)
        button.setSize(width: size, height: size)
        button.accessibilityLabel = label
        return button
    }

    /// Language button: globe + short code ("EN", "हिं", "मै"…). Tapping opens a menu with all 5 languages.
    /// (Name kept as `languageToggle` so existing screens didn't need changes.)
    static func languageToggle(onDark: Bool) -> UIButton {
        let current = LanguageManager.shared.current
        var config = UIButton.Configuration.plain()
        config.baseForegroundColor = onDark ? .white : Theme.navy
        config.image = UIImage(systemName: "globe", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))?
            .withTintColor(Theme.accent, renderingMode: .alwaysOriginal)
        config.imagePadding = 6
        config.attributedTitle = AttributedString(current.shortCode + " ▾",
                                                  attributes: AttributeContainer([.font: Theme.font(14, .semibold)]))
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12)
        config.background.cornerRadius = 22
        config.background.strokeColor = onDark ? UIColor.white.withAlphaComponent(0.35) : Theme.border
        config.background.strokeWidth = 1
        config.background.backgroundColor = onDark ? UIColor.white.withAlphaComponent(0.08) : .white

        let button = UIButton(configuration: config)
        button.menu = UIMenu(title: L.s("lang.choose"), children: AppLanguage.allCases.map { language in
            UIAction(title: language.displayName,
                     subtitle: language.englishName,
                     state: language == current ? .on : .off) { _ in
                LanguageManager.shared.current = language
            }
        })
        button.showsMenuAsPrimaryAction = true
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        button.accessibilityLabel = "Language: \(current.englishName)"
        return button
    }
}

// MARK: - Small views

/// Coloured rounded square with an SF Symbol (quick actions, settings rows).
final class IconTile: UIView {
    init(symbol: String, tint: UIColor, background: UIColor, size: CGFloat = 64, radius: CGFloat = 20, pointSize: CGFloat = 24) {
        super.init(frame: .zero)
        backgroundColor = background
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        let image = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)))
        image.tintColor = tint
        image.contentMode = .center
        addSubview(image)
        image.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([image.centerXAnchor.constraint(equalTo: centerXAnchor),
                                     image.centerYAnchor.constraint(equalTo: centerYAnchor)])
        setSize(width: size, height: size)
        isAccessibilityElement = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// Small coloured badge ("Open", "Soon", "Interchange").
final class BadgeLabel: UILabel {
    private let insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)

    init(_ text: String, color: UIColor, background: UIColor) {
        super.init(frame: .zero)
        self.text = text
        font = Theme.font(12, .bold)
        textColor = color
        backgroundColor = background
        layer.cornerRadius = 8
        layer.masksToBounds = true
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func drawText(in rect: CGRect) { super.drawText(in: rect.inset(by: insets)) }
    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right, height: size.height + insets.top + insets.bottom)
    }

    static func status(_ open: Bool) -> BadgeLabel {
        open ? BadgeLabel(L.s("stations.open"), color: Theme.green, background: Theme.greenBg)
             : BadgeLabel(L.s("stations.soon"), color: Theme.textSecondary, background: UIColor(hex: "#EEF0F4"))
    }
}

/// Section title row with optional "See all".
final class SectionHeader: UIStackView {
    init(_ title: String, action: (String, () -> Void)? = nil) {
        super.init(frame: .zero)
        axis = .horizontal
        alignment = .firstBaseline
        let label = UILabel(title, font: Theme.font(18, .semibold, rounded: true))
        label.accessibilityTraits = .header
        addArrangedSubview(label)
        addArrangedSubview(UIView())
        if let action {
            let button = UIButton(type: .system, primaryAction: UIAction { _ in action.1() })
            button.setTitle(action.0, for: .normal)
            button.titleLabel?.font = Theme.font(14, .semibold)
            button.tintColor = Theme.blueLine
            addArrangedSubview(button)
        }
    }
    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

/// Dark rounded header used on Home, Planner and Result.
final class NavyHeaderView: UIView {
    init(bottomRadius: CGFloat = 28) {
        super.init(frame: .zero)
        backgroundColor = Theme.navy
        layer.cornerRadius = bottomRadius
        layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        layer.cornerCurve = .continuous
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

// MARK: - Overscroll fill

extension UIView {
    /// Adds a tall navy block above `header` so pulling a page down shows navy instead of white.
    /// Call on the view that holds the header (inside the scroll view).
    func addOverscrollFill(above header: UIView, color: UIColor = Theme.navy) {
        let fill = UIView()
        fill.backgroundColor = color
        fill.isUserInteractionEnabled = false
        insertSubview(fill, belowSubview: header)
        fill.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            fill.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            fill.bottomAnchor.constraint(equalTo: header.topAnchor, constant: 40),   // stops above the rounded corners
            fill.heightAnchor.constraint(equalToConstant: 2000)
        ])
    }
}

// MARK: - Image loading (asset name or URL)

enum ImageLoader {
    private static let cache = NSCache<NSURL, UIImage>()

    /// Shows the asset image at once, then replaces it with the remote photo when `url` is set.
    @MainActor
    static func load(into imageView: UIImageView, asset: String, url: URL?) {
        imageView.image = UIImage(named: asset)
        guard let url else { return }
        if let cached = cache.object(forKey: url as NSURL) { imageView.image = cached; return }
        let tag = url.absoluteString.hashValue
        imageView.tag = tag
        URLSession.shared.dataTask(with: url) { [weak imageView] data, _, _ in
            guard let data, let image = UIImage(data: data) else { return }
            cache.setObject(image, forKey: url as NSURL)
            DispatchQueue.main.async {
                guard let imageView, imageView.tag == tag else { return }
                imageView.image = image
            }
        }.resume()
    }
}

// MARK: - Haptics

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
