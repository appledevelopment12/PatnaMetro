//
//  LanguageVC.swift
//  Patna Metro
//
//  First-launch language picker (English / हिंदी).
//

import UIKit

final class LanguageVC: UIViewController {

    var onContinue: (() -> Void)?

    private var optionViews: [AppLanguage: UIButton] = [:]
    private let titleLabel = UILabel(font: Theme.font(28, .bold, rounded: true), lines: 0)
    private let subtitleLabel = UILabel(font: Theme.font(16), color: Theme.textSecondary, lines: 0)
    private let noteLabel = UILabel(font: Theme.font(14), color: Theme.textSecondary, lines: 0)
    private let continueButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background

        let icon = IconTile(symbol: "character.bubble", tint: .white, background: Theme.navy, size: 56, radius: 16, pointSize: 24)
        let header = UIStackView([icon, titleLabel, subtitleLabel], spacing: 10, alignment: .leading)
        header.setCustomSpacing(18, after: icon)

        let options = UIStackView(spacing: 10)
        for language in AppLanguage.allCases {
            let button = makeOption(language)
            optionViews[language] = button
            options.addArrangedSubview(button)
        }

        let noteIcon = UIImageView(image: UIImage(systemName: "info.circle"))
        noteIcon.tintColor = Theme.blueLine
        noteIcon.setContentHuggingPriority(.required, for: .horizontal)
        let note = UIStackView([noteIcon, noteLabel], axis: .horizontal, spacing: 12, alignment: .top)
        let noteCard = UIView()
        noteCard.applyCardStyle(radius: 16)
        noteCard.addSubview(note)
        note.pinEdges(to: noteCard, insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))

        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = Theme.navy
        config.cornerStyle = .large
        config.image = UIImage(systemName: "arrow.right", withConfiguration: UIImage.SymbolConfiguration(weight: .bold))?
            .withTintColor(Theme.accent, renderingMode: .alwaysOriginal)
        config.imagePlacement = .trailing
        config.imagePadding = 10
        continueButton.configuration = config
        continueButton.setSize(height: 56)
        continueButton.addAction(UIAction { [weak self] _ in
            LanguageManager.shared.hasChosenLanguage = true
            self?.onContinue?()
        }, for: .touchUpInside)

        // 5 languages may not fit small phones: options scroll, Continue stays at the bottom.
        let scroll = ButtonFriendlyScrollView()
        scroll.alwaysBounceVertical = true
        let stack = UIStackView([header, options, noteCard], spacing: 24)
        scroll.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(continueButton)
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: continueButton.topAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -24),
            scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            continueButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            continueButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            continueButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])

        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: .languageDidChange, object: nil)
        refresh()
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    private func makeOption(_ language: AppLanguage) -> UIButton {
        let button = UIButton(type: .custom)
        button.applyCardStyle(radius: 18, border: true)
        button.layer.borderWidth = 2
        button.setSize(height: 74)
        button.accessibilityLabel = "\(language.displayName), \(language.englishName)"
        button.accessibilityTraits.insert(.button)

        let glyph = UILabel(language == .english ? "Aa" : language.shortCode, font: Theme.font(20, .bold, rounded: true), align: .center)
        let tints: [AppLanguage: String] = [.english: "#E8F1FC", .hindi: "#FDF1DF", .maithili: "#FCECEA", .bhojpuri: "#E3F6EA", .magahi: "#EEF2FA"]
        glyph.backgroundColor = UIColor(hex: tints[language] ?? "#EEF2FA")
        glyph.layer.cornerRadius = 14
        glyph.layer.masksToBounds = true
        glyph.setSize(width: 48, height: 48)

        let name = UILabel(language.displayName, font: Theme.font(19, .semibold))
        let native = UILabel(language.sample, font: Theme.font(13), color: Theme.textSecondary)
        let texts = UIStackView([name, native], spacing: 2)

        let radio = UIImageView()
        radio.tag = 99
        radio.setSize(width: 26, height: 26)

        let row = UIStackView([glyph, texts, radio], axis: .horizontal, spacing: 16, alignment: .center)
        row.isUserInteractionEnabled = false
        button.addSubview(row)
        row.pinEdges(to: button, insets: UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16))

        button.addAction(UIAction { _ in
            Haptics.tap()
            LanguageManager.shared.current = language
        }, for: .touchUpInside)
        return button
    }

    @objc private func refresh() {
        titleLabel.text = L.s("lang.title")
        subtitleLabel.text = L.s("lang.subtitle")
        noteLabel.text = L.s("lang.note")
        continueButton.configuration?.attributedTitle = AttributedString(L.s("lang.continue"),
            attributes: AttributeContainer([.font: Theme.font(17, .semibold, rounded: true), .foregroundColor: UIColor.white]))

        for (language, button) in optionViews {
            let selected = language == LanguageManager.shared.current
            button.layer.borderColor = (selected ? Theme.navy : Theme.border).cgColor
            button.accessibilityTraits = selected ? [.button, .selected] : [.button]
            if let radio = button.viewWithTag(99) as? UIImageView {
                radio.image = UIImage(systemName: selected ? "largecircle.fill.circle" : "circle")
                radio.tintColor = selected ? Theme.accent : UIColor(hex: "#B5BDCC")
            }
        }
    }
}
