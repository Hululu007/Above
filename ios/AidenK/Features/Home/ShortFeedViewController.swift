import AVFoundation
import UIKit

/// 垂直分页的短视频流。形式上对齐 MyDouyin：一屏一条、上下滑切换，
/// 当前页才加载播放地址，AP 层始终只有一个 AVPlayer，避免多实例抢音频。
final class ShortFeedViewController: UIViewController {

    let mode: String
    private var cards: [MediaCard]

    private let player = AVPlayer()
    private let playerLayer = AVPlayerLayer()
    private let collectionView: UICollectionView
    private let flow = UICollectionViewFlowLayout()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let errorLabel = UILabel()
    private let pauseButton = UIButton(type: .system)

    private var currentIndex = 0
    private var loadToken = 0
    private var itemObservation: NSKeyValueObservation?
    private var session: PlaySession?

    init(mode: String, cards: [MediaCard]) {
        self.mode = mode
        self.cards = cards
        flow.scrollDirection = .vertical
        flow.minimumLineSpacing = 0
        flow.minimumInteritemSpacing = 0
        flow.sectionInset = .zero
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: flow)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        itemObservation?.invalidate()
        player.pause()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        view.clipsToBounds = true

        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        playerLayer.backgroundColor = UIColor.black.cgColor
        view.layer.addSublayer(playerLayer)
        player.actionAtItemEnd = .pause

        collectionView.backgroundColor = .clear
        collectionView.isOpaque = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceVertical = false
        collectionView.isPagingEnabled = true
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(ShortFeedCell.self, forCellWithReuseIdentifier: ShortFeedCell.reuseID)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        spinner.color = .white
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)

        errorLabel.font = Theme.exactFont(ofSize: 13, weight: .regular)
        errorLabel.textColor = UIColor(white: 1, alpha: 0.72)
        errorLabel.numberOfLines = 3
        errorLabel.textAlignment = .center
        errorLabel.isHidden = true
        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(errorLabel)

        pauseButton.setImage(UIImage(systemName: "play.fill"), for: .normal)
        pauseButton.tintColor = .white
        pauseButton.backgroundColor = UIColor(white: 0, alpha: 0.38)
        pauseButton.layer.cornerRadius = 30
        pauseButton.isHidden = true
        pauseButton.translatesAutoresizingMaskIntoConstraints = false
        pauseButton.addTarget(self, action: #selector(togglePlayback), for: .touchUpInside)
        view.addSubview(pauseButton)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor),

            errorLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            errorLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            errorLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),

            pauseButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            pauseButton.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            pauseButton.widthAnchor.constraint(equalToConstant: 60),
            pauseButton.heightAnchor.constraint(equalToConstant: 60)
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(togglePlayback))
        tap.cancelsTouchesInView = false
        collectionView.addGestureRecognizer(tap)

        NotificationCenter.default.addObserver(self, selector: #selector(appWillResign), name: UIApplication.willResignActiveNotification, object: nil)
        loaded(index: 0)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        if player.currentItem != nil { player.play() }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        player.pause()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playerLayer.frame = view.bounds
        applyItemSize()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // The Home container may only resolve its height after the first
        // layout pass; re-apply the page size before paging is used.
        applyItemSize()
    }

    private func applyItemSize() {
        let size = collectionView.bounds.size
        guard size.width > 0, size.height > 0, flow.itemSize != size else { return }
        flow.itemSize = size
        flow.invalidateLayout()
        collectionView.collectionViewLayout.invalidateLayout()
    }

    func update(cards: [MediaCard]) {
        guard !cards.isEmpty else { return }
        guard cards.map(\.identity) != self.cards.map(\.identity) else { return }
        let previous = self.cards[safe: currentIndex]?.identity
        self.cards = cards
        collectionView.reloadData()
        if let previous,
           let index = cards.firstIndex(where: { $0.identity == previous }) {
            currentIndex = index
            collectionView.scrollToItem(at: IndexPath(item: index, section: 0), at: .centeredVertically, animated: false)
            loaded(index: index)
        } else {
            currentIndex = 0
            collectionView.setContentOffset(.zero, animated: false)
            loaded(index: 0)
        }
    }

    private func loaded(index: Int) {
        guard cards.indices.contains(index) else { return }
        currentIndex = index
        loadToken += 1
        let token = loadToken
        let card = cards[index]
        spinner.startAnimating()
        spinner.isHidden = false
        errorLabel.isHidden = true
        pauseButton.isHidden = true
        player.pause()
        if let old = session?.sessionId, !old.isEmpty {
            CoreAPI.shared.closePlay(id: old)
        }
        player.replaceCurrentItem(with: nil)
        itemObservation?.invalidate()

        CoreAPI.shared.play(mode: card.source, id: card.id, episodeIndex: 0) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, token == self.loadToken else { return }
                switch result {
                case .success(let session):
                    self.session = session
                    guard let url = CoreAPI.shared.mediaURL(session.streamUrl) else {
                        self.showError("内核没有返回播放地址")
                        return
                    }
                    var options: [String: Any] = [:]
                    if let headers = session.headers, !headers.isEmpty {
                        options["AVURLAssetHTTPHeaderFieldsKey"] = headers
                    }
                    let asset = AVURLAsset(url: url, options: options)
                    let item = AVPlayerItem(asset: asset)
                    item.preferredForwardBufferDuration = 4
                    self.itemObservation = item.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
                        DispatchQueue.main.async {
                            guard let self, token == self.loadToken else { return }
                            switch item.status {
                            case .readyToPlay:
                                self.spinner.stopAnimating()
                                self.spinner.isHidden = true
                                self.playerLayer.videoGravity = .resizeAspectFill
                                self.player.play()
                                self.pauseButton.isHidden = true
                                self.setActiveCell(index, active: true)
                            case .failed:
                                self.showError(item.error?.localizedDescription ?? "视频加载失败")
                            default:
                                break
                            }
                        }
                    }
                    self.player.replaceCurrentItem(with: item)
                case .failure(let error):
                    self.showError(error.localizedDescription)
                }
            }
        }
    }

    private func setActiveCell(_ index: Int, active: Bool) {
        guard let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ShortFeedCell else { return }
        cell.setActive(active)
    }

    private func showError(_ text: String) {
        spinner.stopAnimating()
        spinner.isHidden = true
        pauseButton.isHidden = true
        errorLabel.text = text
        errorLabel.isHidden = false
        if let cell = collectionView.cellForItem(at: IndexPath(item: currentIndex, section: 0)) as? ShortFeedCell {
            cell.setActive(false)
        }
    }

    private func updateIndexFromScroll() {
        guard collectionView.bounds.height > 0 else { return }
        let raw = collectionView.contentOffset.y / collectionView.bounds.height
        let index = min(max(Int(raw.rounded()), 0), max(cards.count - 1, 0))
        guard index != currentIndex else { return }
        loaded(index: index)
    }

    @objc private func togglePlayback() {
        guard player.currentItem != nil else { return }
        if player.timeControlStatus == .playing {
            player.pause()
            pauseButton.isHidden = false
        } else {
            player.play()
            pauseButton.isHidden = true
        }
    }

    @objc private func appWillResign() {
        player.pause()
        pauseButton.isHidden = player.currentItem == nil
    }
}

extension ShortFeedViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        cards.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ShortFeedCell.reuseID, for: indexPath) as! ShortFeedCell
        if let card = cards[safe: indexPath.item] {
            cell.configure(card: card, active: indexPath.item == currentIndex)
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        (cell as? ShortFeedCell)?.setActive(indexPath.item == currentIndex)
    }

    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        (cell as? ShortFeedCell)?.setActive(false)
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        updateIndexFromScroll()
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        updateIndexFromScroll()
    }
}

private final class ShortFeedCell: UICollectionViewCell {
    static let reuseID = "ShortFeedCell"

    private let cover = UIImageView()
    private let shade = CAGradientLayer()
    private let platformPill = UILabel()
    private let authorLabel = UILabel()
    private let titleLabel = UILabel()
    private let durationLabel = UILabel()
    private let rail = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        clipsToBounds = true

        cover.contentMode = .scaleAspectFill
        cover.clipsToBounds = true
        cover.backgroundColor = .black
        cover.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cover)

        shade.colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.15).cgColor, UIColor(white: 0, alpha: 0.86).cgColor]
        shade.locations = [0.35, 0.62, 1]
        contentView.layer.addSublayer(shade)

        platformPill.font = Theme.exactFont(ofSize: 10, weight: .semibold)
        platformPill.textColor = .white
        platformPill.backgroundColor = UIColor(white: 0, alpha: 0.36)
        platformPill.textAlignment = .center
        platformPill.layer.cornerRadius = 8
        platformPill.layer.masksToBounds = true
        platformPill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(platformPill)

        authorLabel.font = Theme.exactFont(ofSize: 15, weight: .semibold)
        authorLabel.textColor = .white
        authorLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(authorLabel)

        titleLabel.font = Theme.exactFont(ofSize: 13, weight: .regular)
        titleLabel.textColor = UIColor(white: 1, alpha: 0.92)
        titleLabel.numberOfLines = 3
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)

        durationLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        durationLabel.textColor = UIColor(white: 1, alpha: 0.82)
        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(durationLabel)

        rail.axis = .vertical
        rail.spacing = 18
        rail.alignment = .center
        rail.translatesAutoresizingMaskIntoConstraints = false
        for symbol in ["heart", "bubble.right", "bookmark", "arrowshape.turn.up.right"] {
            let button = UIButton(type: .system)
            button.setImage(UIImage(systemName: symbol), for: .normal)
            button.tintColor = .white
            button.backgroundColor = UIColor(white: 0, alpha: 0.30)
            button.layer.cornerRadius = 20
            button.widthAnchor.constraint(equalToConstant: 40).isActive = true
            button.heightAnchor.constraint(equalToConstant: 40).isActive = true
            rail.addArrangedSubview(button)
        }
        contentView.addSubview(rail)

        NSLayoutConstraint.activate([
            cover.topAnchor.constraint(equalTo: contentView.topAnchor),
            cover.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            cover.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            platformPill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            platformPill.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            platformPill.heightAnchor.constraint(equalToConstant: 20),
            platformPill.widthAnchor.constraint(greaterThanOrEqualToConstant: 46),

            rail.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),
            rail.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),

            authorLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 18),
            authorLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -78),
            authorLabel.bottomAnchor.constraint(equalTo: titleLabel.topAnchor, constant: -6),

            titleLabel.leadingAnchor.constraint(equalTo: authorLabel.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: authorLabel.trailingAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -40),

            durationLabel.leadingAnchor.constraint(equalTo: authorLabel.leadingAnchor),
            durationLabel.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shade.frame = contentView.bounds
        CATransaction.commit()
    }

    func configure(card: MediaCard, active: Bool) {
        cover.setImage(CoreAPI.shared.imageURL(raw: card.cover, source: card.source))
        platformPill.text = " \(Theme.shortName(for: card.source)) "
        authorLabel.text = card.author.map { "@\($0)" } ?? card.platformName
        titleLabel.text = card.displayTitle
        if let duration = card.durationSec, duration > 0 {
            durationLabel.text = Self.time(duration)
            durationLabel.isHidden = false
        } else {
            durationLabel.isHidden = true
        }
        setActive(active)
    }

    func setActive(_ active: Bool) {
        cover.isHidden = active
        shade.isHidden = false
    }

    private static func time(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}
