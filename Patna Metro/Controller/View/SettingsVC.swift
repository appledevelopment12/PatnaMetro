//
//  SettingsVC.swift
//  Patna Metro
//
//  Language (English / हिंदी), preferences, offline data, recent searches, about.
//

import UIKit

enum AppPreferences {
    private static let alertsKey = "PatnaMetro.pref.alerts"
    private static let bilingualKey = "PatnaMetro.pref.bilingual"

    static var serviceAlerts: Bool {
        get { UserDefaults.standard.object(forKey: alertsKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: alertsKey) }
    }
    /// When off, the second-language name under station names is hidden.
    static var bilingualNames: Bool {
        get { UserDefaults.standard.object(forKey: bilingualKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: bilingualKey) }
    }
}

final class SettingsVC: UIViewController {

    private let repository = StationRepository.shared
    private let dataLabel = UILabel(font: Theme.font(12), color: Theme.textSecondary, lines: 0)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L.s("settings.title")
        view.backgroundColor = Theme.background

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.contentInsetAdjustmentBehavior = .never
        view.addSubview(scroll)
        scroll.pinEdges(to: view)
        let page = UIView()
        scroll.addSubview(page)
        page.pinEdges(to: scroll)
        page.widthAnchor.constraint(equalTo: scroll.widthAnchor).isActive = true

        // Navy header: title + language switch (no empty navigation-bar space)
        let header = NavyHeaderView()
        page.addSubview(header)
        header.translatesAutoresizingMaskIntoConstraints = false
        page.addOverscrollFill(above: header)
        let headerContent = makeHeaderContent()
        header.addSubview(headerContent)
        headerContent.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView([makePreferencesCard(), makeDataCard(), makeLinksCard(), makeVersionLabel()], spacing: 16)
        page.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let headerTop = headerContent.topAnchor.constraint(equalTo: header.topAnchor, constant: 8)
        headerTopConstraint = headerTop
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: page.topAnchor),
            header.leadingAnchor.constraint(equalTo: page.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: page.trailingAnchor),
            headerTop,
            headerContent.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            headerContent.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            header.bottomAnchor.constraint(equalTo: headerContent.bottomAnchor, constant: 24),

            stack.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: page.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: page.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: page.bottomAnchor, constant: -24)
        ])
        scrollView = scroll
        NotificationCenter.default.addObserver(self, selector: #selector(updateDataLabel), name: .stationsDidUpdate, object: nil)
        updateDataLabel()
    }

    private var headerTopConstraint: NSLayoutConstraint?
    private weak var scrollView: UIScrollView?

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
        scrollView?.contentInset.bottom = view.safeAreaInsets.bottom
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    deinit { NotificationCenter.default.removeObserver(self) }

    // MARK: Cards

    private func makeHeaderContent() -> UIView {
        let title = UILabel(L.s("settings.title"), font: Theme.font(28, .bold, rounded: true), color: .white)
        title.accessibilityTraits = .header

        let icon = UIImageView(image: UIImage(systemName: "character.bubble"))
        icon.tintColor = Theme.accent
        let langTitle = UILabel(L.s("settings.language"), font: Theme.font(16, .semibold, rounded: true), color: .white)
        let langHeader = UIStackView([icon, langTitle, UIView()], axis: .horizontal, spacing: 10, alignment: .center)

        // 5 languages in two rows (3 + 2).
        let buttons = UIStackView(spacing: 6)
        buttons.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        buttons.layer.cornerRadius = 14
        buttons.isLayoutMarginsRelativeArrangement = true
        buttons.layoutMargins = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
        var currentRow = UIStackView(axis: .horizontal, spacing: 6, distribution: .fillEqually)
        for (index, language) in AppLanguage.allCases.enumerated() {
            if index == 3 {
                buttons.addArrangedSubview(currentRow)
                currentRow = UIStackView(axis: .horizontal, spacing: 6, distribution: .fillEqually)
            }
            let selected = language == LanguageManager.shared.current
            var config = UIButton.Configuration.filled()
            config.baseBackgroundColor = selected ? Theme.accent : .clear
            config.baseForegroundColor = selected ? Theme.navy : .white
            config.background.cornerRadius = 10
            config.attributedTitle = AttributedString(language.displayName, attributes: AttributeContainer([.font: Theme.font(16, .semibold, rounded: true)]))
            let button = UIButton(configuration: config, primaryAction: UIAction { _ in
                Haptics.tap()
                LanguageManager.shared.current = language   // whole app rebuilds in the new language
            })
            button.setSize(height: 46)
            button.accessibilityTraits = selected ? [.button, .selected] : [.button]
            button.accessibilityLabel = "\(language.displayName), \(language.englishName)"
            currentRow.addArrangedSubview(button)
        }
        buttons.addArrangedSubview(currentRow)
        let note = UILabel(L.s("settings.languageNote"), font: Theme.font(13), color: UIColor.white.withAlphaComponent(0.75), lines: 0)

        let stack = UIStackView([title, langHeader, buttons, note], spacing: 14)
        stack.setCustomSpacing(22, after: title)
        return stack
    }

    private func makePreferencesCard() -> UIView {
        let card = UIStackView(spacing: 0)
        card.applyCardStyle(radius: 20)
        card.addArrangedSubview(toggleRow(symbol: "bell", tint: Theme.blueLine, bg: UIColor(hex: "#E8F1FC"),
                                          title: L.s("settings.alerts"), subtitle: L.s("settings.alerts.sub"),
                                          isOn: AppPreferences.serviceAlerts) { AppPreferences.serviceAlerts = $0 })
        card.addArrangedSubview(divider())
        card.addArrangedSubview(toggleRow(symbol: "textformat", tint: Theme.warningIcon, bg: UIColor(hex: "#FDF1DF"),
                                          title: L.s("settings.bilingual"), subtitle: L.s("settings.bilingual.sub"),
                                          isOn: AppPreferences.bilingualNames) { AppPreferences.bilingualNames = $0 })
        return card
    }

    private func makeDataCard() -> UIView {
        let card = UIView()
        card.applyCardStyle(radius: 20)
        let icon = IconTile(symbol: "arrow.clockwise", tint: Theme.green, background: Theme.greenBg, size: 40, radius: 12, pointSize: 16)
        let texts = UIStackView([UILabel(L.s("settings.data"), font: Theme.font(15, .semibold)), dataLabel], spacing: 2)
        var config = UIButton.Configuration.gray()
        config.attributedTitle = AttributedString(L.s("settings.update"), attributes: AttributeContainer([.font: Theme.font(14, .semibold)]))
        config.baseForegroundColor = Theme.navy
        config.showsActivityIndicator = false
        let update = UIButton(configuration: config)
        update.setContentHuggingPriority(.required, for: .horizontal)
        update.addAction(UIAction { [weak self, weak update] _ in
            update?.configuration?.showsActivityIndicator = true
            Task { @MainActor in
                await StationRepository.shared.refresh()
                update?.configuration?.showsActivityIndicator = false
                if let error = StationRepository.shared.lastError {
                    self?.showError(error)
                } else {
                    Haptics.success()
                    self?.showAlert(message: L.s("settings.updated"))
                }
            }
        }, for: .touchUpInside)
        let row = UIStackView([icon, texts, update], axis: .horizontal, spacing: 12, alignment: .center)
        card.addSubview(row)
        row.pinEdges(to: card, insets: UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16))
        return card
    }

    private func makeLinksCard() -> UIView {
        let card = UIStackView(spacing: 0)
        card.applyCardStyle(radius: 20)
        card.addArrangedSubview(linkRow(L.s("settings.clearRecent"), symbol: "trash", destructive: true) { [weak self] in
            RecentSearchStore.shared.clear()
            Haptics.success()
            self?.showAlert(message: L.s("settings.cleared"))
        })
        card.addArrangedSubview(divider())
        card.addArrangedSubview(linkRow(L.s("settings.about"), symbol: "info.circle", destructive: false) { [weak self] in
            self?.showAlert(message: "\(L.s("app.name"))\n\(L.f("settings.version", Self.appVersion))")
        })
        return card
    }

    private func makeVersionLabel() -> UIView {
        UILabel("\(L.s("app.name")) · \(L.f("settings.version", Self.appVersion))", font: Theme.font(12), color: Theme.textMuted, align: .center)
    }

    // MARK: Rows

    private func toggleRow(symbol: String, tint: UIColor, bg: UIColor, title: String, subtitle: String,
                           isOn: Bool, onChange: @escaping (Bool) -> Void) -> UIView {
        let icon = IconTile(symbol: symbol, tint: tint, background: bg, size: 40, radius: 12, pointSize: 16)
        let texts = UIStackView([UILabel(title, font: Theme.font(15, .semibold), lines: 0),
                                 UILabel(subtitle, font: Theme.font(12), color: Theme.textSecondary, lines: 0)], spacing: 2)
        let toggle = UISwitch()
        toggle.isOn = isOn
        toggle.onTintColor = Theme.green
        toggle.accessibilityLabel = title
        toggle.addAction(UIAction { [weak toggle] _ in onChange(toggle?.isOn ?? false) }, for: .valueChanged)
        let row = UIStackView([icon, texts, toggle], axis: .horizontal, spacing: 12, alignment: .center)
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        return row
    }

    private func linkRow(_ title: String, symbol: String, destructive: Bool, action: @escaping () -> Void) -> UIView {
        let button = UIButton(type: .custom)
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = destructive ? Theme.redLine : Theme.navy
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let label = UILabel(title, font: Theme.font(15, .medium), color: destructive ? Theme.redLine : Theme.text)
        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = Theme.textMuted
        let row = UIStackView([icon, label, UIView(), chevron], axis: .horizontal, spacing: 12, alignment: .center)
        row.isUserInteractionEnabled = false
        button.addSubview(row)
        row.pinEdges(to: button, insets: UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16))
        button.accessibilityLabel = title
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

    private func divider() -> UIView {
        let line = UIView()
        line.backgroundColor = Theme.divider
        line.setSize(height: 1)
        return line
    }

    @objc private func updateDataLabel() {
        dataLabel.text = repository.source.displayText
    }

    private static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}
