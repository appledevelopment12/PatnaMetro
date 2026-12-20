//
//  BannerCarouselView.swift
//  Patna Metro
//
//  Auto-sliding picture banners for Home.
//  • Uses images from Assets (banner_launch, banner_golghar, …).
//    To use real photos: drop a photo in Assets with the SAME name, or set `remoteURL`
//    (e.g. from your backend) and it is downloaded and cached automatically.
//  • Pauses while the user drags, loops forever, stops auto-play with Reduce Motion.
//

import UIKit

struct BannerItem {
    let imageName: String
    var remoteURL: URL? = nil
    let chip: String
    let title: String
    let subtitle: String
    var action: (() -> Void)? = nil
}

final class BannerCarouselView: UIView, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {

    var items: [BannerItem] = [] {
        didSet {
            collectionView.reloadData()
            pageControl.numberOfPages = items.count
            pageControl.currentPage = 0
            restartTimer()
        }
    }
    var interval: TimeInterval = 3.5

    private let collectionView: UICollectionView
    private let pageControl = UIPageControl()
    private var timer: Timer?

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(frame: frame)

        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.backgroundColor = .clear
        collectionView.layer.cornerRadius = 22
        collectionView.layer.cornerCurve = .continuous
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(BannerCell.self, forCellWithReuseIdentifier: BannerCell.id)

        pageControl.currentPageIndicatorTintColor = Theme.navy
        pageControl.pageIndicatorTintColor = UIColor(hex: "#C5CCDA")
        pageControl.addTarget(self, action: #selector(pageTapped), for: .valueChanged)

        let stack = UIStackView([collectionView, pageControl], spacing: 4)
        addSubview(stack)
        stack.pinEdges(to: self)
        collectionView.heightAnchor.constraint(equalTo: collectionView.widthAnchor, multiplier: 158.0 / 342.0).isActive = true

        NotificationCenter.default.addObserver(self, selector: #selector(restartTimer),
                                               name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        timer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        window == nil ? timer?.invalidate() : restartTimer()
    }

    // MARK: Auto-play

    @objc private func restartTimer() {
        timer?.invalidate()
        guard window != nil, items.count > 1, !UIAccessibility.isReduceMotionEnabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            // Scheduled on the main run loop, so this is already the main thread.
            MainActor.assumeIsolated { self?.advance() }
        }
    }

    private func advance() {
        guard !items.isEmpty, collectionView.bounds.width > 0 else { return }
        let next = (pageControl.currentPage + 1) % items.count
        scroll(to: next, animated: true)
    }

    private func scroll(to index: Int, animated: Bool) {
        collectionView.scrollToItem(at: IndexPath(item: index, section: 0), at: .centeredHorizontally, animated: animated)
        pageControl.currentPage = index
    }

    @objc private func pageTapped() {
        scroll(to: pageControl.currentPage, animated: true)
        restartTimer()
    }

    // MARK: Collection view

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { items.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BannerCell.id, for: indexPath) as! BannerCell
        cell.configure(items[indexPath.item])
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        collectionView.bounds.size
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        Haptics.tap()
        items[indexPath.item].action?()
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { timer?.invalidate() }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        guard scrollView.bounds.width > 0 else { return }
        pageControl.currentPage = Int(round(scrollView.contentOffset.x / scrollView.bounds.width))
        restartTimer()
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        guard scrollView.bounds.width > 0 else { return }
        pageControl.currentPage = Int(round(scrollView.contentOffset.x / scrollView.bounds.width))
    }
}

// MARK: - Cell

/// Shared cache for downloaded banner photos.
private let bannerImageCache = NSCache<NSURL, UIImage>()

private final class BannerCell: UICollectionViewCell {
    static let id = "BannerCell"

    private let imageView = UIImageView()
    private let scrim = CAGradientLayer()
    private let chip = BadgeLabel("", color: .white, background: UIColor.white.withAlphaComponent(0.22))
    private let titleLabel = UILabel(font: Theme.font(21, .bold, rounded: true), color: .white, lines: 2)
    private let subtitleLabel = UILabel(font: Theme.font(13, .medium), color: UIColor.white.withAlphaComponent(0.92), lines: 2)
    private var loadTask: URLSessionDataTask?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        contentView.addSubview(imageView)
        imageView.pinEdges(to: contentView)

        // Dark fade on the left so white text is always readable on any photo.
        scrim.colors = [UIColor(white: 0, alpha: 0.62).cgColor, UIColor(white: 0, alpha: 0.0).cgColor]
        scrim.startPoint = CGPoint(x: 0, y: 0.5)
        scrim.endPoint = CGPoint(x: 0.75, y: 0.5)
        contentView.layer.addSublayer(scrim)

        let text = UIStackView([chip, titleLabel, subtitleLabel], spacing: 6, alignment: .leading)
        contentView.addSubview(text)
        text.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            text.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            text.widthAnchor.constraint(equalTo: contentView.widthAnchor, multiplier: 0.6)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrim.frame = contentView.bounds
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        loadTask?.cancel()
    }

    func configure(_ item: BannerItem) {
        chip.text = item.chip
        chip.invalidateIntrinsicContentSize()
        titleLabel.text = item.title
        subtitleLabel.text = item.subtitle
        accessibilityLabel = "\(item.title). \(item.subtitle)"
        imageView.image = UIImage(named: item.imageName)

        guard let url = item.remoteURL else { return }
        if let cached = bannerImageCache.object(forKey: url as NSURL) {
            imageView.image = cached
            return
        }
        loadTask = URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data, let image = UIImage(data: data) else { return }
            bannerImageCache.setObject(image, forKey: url as NSURL)
            DispatchQueue.main.async { self?.imageView.image = image }
        }
        loadTask?.resume()
    }
}
