//
//  SplashVC.swift
//  Patna Metro
//
//  Animated launch: Blue/Red ring draws in, "M" appears, name fades up,
//  a metro train slides along the skyline. Respects Reduce Motion.
//

import UIKit

final class SplashVC: UIViewController {

    var onFinish: (() -> Void)?

    private let logoView = UIView()
    private let titleLabel = UILabel(L.s("app.name"), font: Theme.font(34, .bold, rounded: true), color: .white, align: .center)
    private let subtitleLabel = UILabel(LanguageManager.shared.isHindi ? "Patna Metro" : "पटना मेट्रो",
                                        font: Theme.font(18, .medium), color: Theme.accent, align: .center)
    private let taglineLabel = UILabel(L.s("splash.tagline"), font: Theme.font(16), color: UIColor.white.withAlphaComponent(0.75), lines: 0, align: .center)
    private let skylineView = UIImageView()
    private let trainView = UIImageView()
    private var ringLayers: [CAShapeLayer] = []
    private var mLayer = CAShapeLayer()
    private var didAnimate = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.navy
        buildLogo()

        let textStack = UIStackView([titleLabel, subtitleLabel], spacing: 4)
        let mainStack = UIStackView([logoView, textStack, taglineLabel], spacing: 24, alignment: .center)
        view.addSubview(mainStack)
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        skylineView.image = Self.skylineImage(width: 390)
        trainView.image = Self.trainImage()
        view.addSubview(skylineView)
        view.addSubview(trainView)
        skylineView.translatesAutoresizingMaskIntoConstraints = false
        trainView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            mainStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            mainStack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -110),
            mainStack.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -64),
            logoView.widthAnchor.constraint(equalToConstant: 120),
            logoView.heightAnchor.constraint(equalToConstant: 120),

            skylineView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            skylineView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            skylineView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -150),
            skylineView.heightAnchor.constraint(equalToConstant: 140),

            trainView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            trainView.bottomAnchor.constraint(equalTo: skylineView.bottomAnchor, constant: -18)
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didAnimate else { return }
        didAnimate = true
        UIAccessibility.isReduceMotionEnabled ? showStatic() : animate()
    }

    // MARK: Logo

    private func buildLogo() {
        let center = CGPoint(x: 60, y: 60)
        let track = CAShapeLayer()
        track.path = UIBezierPath(arcCenter: center, radius: 48, startAngle: 0, endAngle: .pi * 2, clockwise: true).cgPath
        track.strokeColor = UIColor.white.withAlphaComponent(0.12).cgColor
        track.fillColor = UIColor.clear.cgColor
        track.lineWidth = 10
        logoView.layer.addSublayer(track)

        for (i, color) in [UIColor(hex: "#1E88E5"), UIColor(hex: "#E53935")].enumerated() {
            let start = -CGFloat.pi / 2 + CGFloat(i) * .pi
            let ring = CAShapeLayer()
            ring.path = UIBezierPath(arcCenter: center, radius: 48, startAngle: start, endAngle: start + .pi, clockwise: true).cgPath
            ring.strokeColor = color.cgColor
            ring.fillColor = UIColor.clear.cgColor
            ring.lineWidth = 10
            ring.lineCap = .round
            logoView.layer.addSublayer(ring)
            ringLayers.append(ring)
        }

        let m = UIBezierPath()
        m.move(to: CGPoint(x: 38, y: 80)); m.addLine(to: CGPoint(x: 38, y: 42))
        m.addLine(to: CGPoint(x: 60, y: 68)); m.addLine(to: CGPoint(x: 82, y: 42)); m.addLine(to: CGPoint(x: 82, y: 80))
        mLayer.path = m.cgPath
        mLayer.strokeColor = UIColor.white.cgColor
        mLayer.fillColor = UIColor.clear.cgColor
        mLayer.lineWidth = 8
        mLayer.lineCap = .round
        mLayer.lineJoin = .round
        logoView.layer.addSublayer(mLayer)
        logoView.isAccessibilityElement = true
        logoView.accessibilityLabel = L.s("app.name")
    }

    // MARK: Animation

    private func animate() {
        for layer in ringLayers + [mLayer] {
            let draw = CABasicAnimation(keyPath: "strokeEnd")
            draw.fromValue = 0
            draw.toValue = 1
            draw.duration = layer === mLayer ? 0.6 : 1.0
            draw.beginTime = CACurrentMediaTime() + (layer === mLayer ? 0.7 : 0.1)
            draw.fillMode = .backwards
            draw.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(draw, forKey: "draw")
        }

        logoView.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        logoView.alpha = 0
        UIView.animate(withDuration: 0.8, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.4) {
            self.logoView.transform = .identity
            self.logoView.alpha = 1
        }

        for (i, label) in [titleLabel, subtitleLabel, taglineLabel].enumerated() {
            label.alpha = 0
            label.transform = CGAffineTransform(translationX: 0, y: 20)
            UIView.animate(withDuration: 0.6, delay: 0.5 + Double(i) * 0.15, options: .curveEaseOut) {
                label.alpha = 1
                label.transform = .identity
            }
        }

        trainView.transform = CGAffineTransform(translationX: -view.bounds.width, y: 0)
        UIView.animate(withDuration: 1.4, delay: 0.3, options: .curveEaseOut) {
            self.trainView.transform = .identity
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in self?.finish() }
    }

    private func showStatic() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.finish() }
    }

    private func finish() {
        guard let onFinish else { return }
        self.onFinish = nil
        onFinish()
    }

    // MARK: Drawings

    static func trainImage() -> UIImage {
        let size = CGSize(width: 250, height: 38)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor.white.setFill()
            UIBezierPath(roundedRect: CGRect(x: 0, y: 2, width: 76, height: 30), cornerRadius: 6).fill()
            UIBezierPath(roundedRect: CGRect(x: 80, y: 2, width: 76, height: 30), cornerRadius: 6).fill()
            let nose = UIBezierPath()
            nose.move(to: CGPoint(x: 160, y: 2)); nose.addLine(to: CGPoint(x: 222, y: 2))
            nose.addQuadCurve(to: CGPoint(x: 250, y: 32), controlPoint: CGPoint(x: 246, y: 4))
            nose.addLine(to: CGPoint(x: 160, y: 32)); nose.close(); nose.fill()
            UIColor(hex: "#1E88E5").setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 22, width: 250, height: 5)).fill()
            Theme.navy.setFill()
            for x in [8, 28, 48, 88, 108, 128, 168] as [CGFloat] {
                UIBezierPath(roundedRect: CGRect(x: x, y: 8, width: 14, height: 10), cornerRadius: 2).fill()
            }
            let window = UIBezierPath()
            window.move(to: CGPoint(x: 196, y: 8)); window.addLine(to: CGPoint(x: 218, y: 8))
            window.addQuadCurve(to: CGPoint(x: 232, y: 18), controlPoint: CGPoint(x: 228, y: 9))
            window.addLine(to: CGPoint(x: 196, y: 18)); window.close(); window.fill()
        }
    }

    /// Simple Patna skyline with a Golghar-like dome.
    static func skylineImage(width: CGFloat) -> UIImage {
        let size = CGSize(width: width, height: 140)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let path = UIBezierPath()
            let w = width / 390
            path.move(to: CGPoint(x: 0, y: 110))
            let pts: [(CGFloat, CGFloat)] = [(40,110),(40,92),(54,92),(54,110),(76,110),(76,70),(86,70),(92,56),(98,56),(104,70),(114,70),(114,110),(144,110),(144,84),(162,84),(162,110),(202,110),(202,80)]
            pts.forEach { path.addLine(to: CGPoint(x: $0.0 * w, y: $0.1)) }
            path.addQuadCurve(to: CGPoint(x: 282 * w, y: 80), controlPoint: CGPoint(x: 242 * w, y: 4))
            [(282,110),(312,110),(312,90),(328,90),(328,110),(390,110)].forEach { path.addLine(to: CGPoint(x: CGFloat($0.0) * w, y: CGFloat($0.1))) }
            UIColor.white.withAlphaComponent(0.16).setStroke()
            path.lineWidth = 2
            path.stroke()
            let rail = UIBezierPath(rect: CGRect(x: 0, y: 124, width: width, height: 2))
            UIColor.white.withAlphaComponent(0.3).setFill()
            rail.fill()
        }
    }
}
