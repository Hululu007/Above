import AVFoundation
import UIKit

/// Full-screen player for all three platforms. The Go core resolves the real
/// play URL plus the headers the site wants; AVPlayer gets both.
final class PlayerViewController: UIViewController {
    private let mode: String
    private let card: MediaCard
    private let detail: Detail?
    private var routeID: String?
    private var episodeIndex: Int

    private var session: PlaySession?
    private var episodes: [Episode] = []

    private let player = AVPlayer()
    private let playerLayer = AVPlayerLayer()
    private let controls = UIView()
    private let topGradient = CAGradientLayer()
    private let bottomGradient = CAGradientLayer()
    private let closeButton = UIButton(type: .system)
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let platformPill = UILabel()
    private let centerPlay = UIButton(type: .system)
    private let slider = UISlider()
    private let elapsedLabel = UILabel()
    private let durationLabel = UILabel()
    private let prevButton = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .large)
    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)

    private var timeObserver: Any?
    private var statusObservation: NSKeyValueObservation?
    private var controlsTimer: Timer?
    private var progressTimer: Timer?
    private var isSeeking = false
    private var controlsVisible = true
    private var duration: Double = 0

    init(mode: String, card: MediaCard, detail: Detail?, episodeIndex: Int, routeID: String?) {
        self.mode = mode
        self.card = card
        self.detail = detail
        self.episodeIndex = episodeIndex
        self.routeID = routeID
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        controlsTimer?.invalidate()
        progressTimer?.invalidate()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        overrideUserInterfaceStyle = .dark

        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspect
        view.layer.addSublayer(playerLayer)
        player.actionAtItemEnd = .pause

        buildControls()
        buildGestures()

        let tap = UITapGestureRecognizer(target: self, action: #selector(toggleControls))
        tap.delegate = self
        view.addGestureRecognizer(tap)

        load(episodeIndex: episodeIndex, routeID: routeID, autoplay: true)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        scheduleControlsHide()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        player.pause()
        saveProgress()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playerLayer.frame = view.bounds
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        topGradient.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: 140 + view.safeAreaInsets.top)
        let bottomHeight: CGFloat = 190 + view.safeAreaInsets.bottom
        bottomGradient.frame = CGRect(x: 0, y: view.bounds.height - bottomHeight, width: view.bounds.width, height: bottomHeight)
        CATransaction.commit()
    }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }

    // MARK: - UI

    private func buildControls() {
        controls.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controls)
        controls.pinToEdges(of: view)

        topGradient.colors = [UIColor(white: 0, alpha: 0.75).cgColor, UIColor.clear.cgColor]
        topGradient.locations = [0, 1]
        controls.layer.addSublayer(topGradient)

        bottomGradient.colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.85).cgColor]
        bottomGradient.locations = [0, 1]
        controls.layer.addSublayer(bottomGradient)

        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.backgroundColor = UIColor(white: 0, alpha: 0.35)
        closeButton.layer.cornerRadius = 18
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        controls.addSubview(closeButton)

        titleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(titleLabel)

        subtitleLabel.font = .systemFont(ofSize: 11)
        subtitleLabel.textColor = UIColor(white: 1, alpha: 0.65)
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(subtitleLabel)

        platformPill.font = .systemFont(ofSize: 10, weight: .semibold)
        platformPill.textColor = .white
        platformPill.backgroundColor = Theme.accent(for: mode)
        platformPill.textAlignment = .center
        platformPill.layer.cornerRadius = 8
        platformPill.layer.masksToBounds = true
        platformPill.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(platformPill)

        centerPlay.setImage(UIImage(systemName: "pause.fill"), for: .normal)
        centerPlay.tintColor = .white
        centerPlay.backgroundColor = UIColor(white: 0, alpha: 0.4)
        centerPlay.layer.cornerRadius = 30
        centerPlay.translatesAutoresizingMaskIntoConstraints = false
        centerPlay.addTarget(self, action: #selector(playPauseTapped), for: .touchUpInside)
        controls.addSubview(centerPlay)

        slider.minimumTrackTintColor = Theme.accent(for: mode)
        slider.maximumTrackTintColor = UIColor(white: 1, alpha: 0.28)
        slider.setThumbImage(UIImage(systemName: "circle.fill")?.withConfiguration(UIImage.SymbolConfiguration(pointSize: 12)), for: .normal)
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.addTarget(self, action: #selector(sliderChanged), for: .valueChanged)
        slider.addTarget(self, action: #selector(sliderTouchDown), for: .touchDown)
        slider.addTarget(self, action: #selector(sliderTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        controls.addSubview(slider)

        for label in [elapsedLabel, durationLabel] {
            label.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
            label.textColor = UIColor(white: 1, alpha: 0.8)
            label.translatesAutoresizingMaskIntoConstraints = false
            controls.addSubview(label)
        }
        elapsedLabel.text = "00:00"
        durationLabel.text = "00:00"

        configure(button: prevButton, symbol: "backward.end.fill")
        configure(button: nextButton, symbol: "forward.end.fill")
        prevButton.addTarget(self, action: #selector(prevTapped), for: .touchUpInside)
        nextButton.addTarget(self, action: #selector(nextTapped), for: .touchUpInside)

        spinner.color = .white
        spinner.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(spinner)

        errorLabel.font = .systemFont(ofSize: 13)
        errorLabel.textColor = UIColor(white: 1, alpha: 0.75)
        errorLabel.numberOfLines = 3
        errorLabel.textAlignment = .center
        errorLabel.isHidden = true
        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(errorLabel)

        retryButton.setTitle("重试", for: .normal)
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .semibold)
        retryButton.backgroundColor = Theme.accent(for: mode)
        retryButton.layer.cornerRadius = 16
        retryButton.contentEdgeInsets = UIEdgeInsets(top: 7, left: 18, bottom: 7, right: 18)
        retryButton.isHidden = true
        retryButton.translatesAutoresizingMaskIntoConstraints = false
        retryButton.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
        controls.addSubview(retryButton)

        NSLayoutConstraint.activate([
            closeButton.leadingAnchor.constraint(equalTo: controls.leadingAnchor, constant: 16),
            closeButton.topAnchor.constraint(equalTo: controls.safeAreaLayoutGuide.topAnchor, constant: 6),
            closeButton.widthAnchor.constraint(equalToConstant: 36),
            closeButton.heightAnchor.constraint(equalToConstant: 36),

            platformPill.leadingAnchor.constraint(equalTo: closeButton.trailingAnchor, constant: 12),
            platformPill.centerYAnchor.constraint(equalTo: closeButton.centerYAnchor),
            platformPill.heightAnchor.constraint(equalToConstant: 16),
            platformPill.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),

            titleLabel.leadingAnchor.constraint(equalTo: closeButton.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: platformPill.bottomAnchor, constant: 4),
            titleLabel.trailingAnchor.constraint(equalTo: controls.trailingAnchor, constant: -60),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            centerPlay.centerXAnchor.constraint(equalTo: controls.centerXAnchor),
            centerPlay.centerYAnchor.constraint(equalTo: controls.centerYAnchor),
            centerPlay.widthAnchor.constraint(equalToConstant: 60),
            centerPlay.heightAnchor.constraint(equalToConstant: 60),

            spinner.centerXAnchor.constraint(equalTo: controls.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: controls.centerYAnchor),

            errorLabel.centerXAnchor.constraint(equalTo: controls.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: controls.centerYAnchor, constant: -20),
            errorLabel.leadingAnchor.constraint(equalTo: controls.leadingAnchor, constant: 40),
            errorLabel.trailingAnchor.constraint(equalTo: controls.trailingAnchor, constant: -40),

            retryButton.centerXAnchor.constraint(equalTo: controls.centerXAnchor),
            retryButton.topAnchor.constraint(equalTo: errorLabel.bottomAnchor, constant: 12),

            slider.leadingAnchor.constraint(equalTo: controls.leadingAnchor, constant: 18),
            slider.trailingAnchor.constraint(equalTo: controls.trailingAnchor, constant: -18),
            slider.bottomAnchor.constraint(equalTo: elapsedLabel.topAnchor, constant: -10),

            elapsedLabel.leadingAnchor.constraint(equalTo: slider.leadingAnchor),
            elapsedLabel.bottomAnchor.constraint(equalTo: controls.safeAreaLayoutGuide.bottomAnchor, constant: -18),

            durationLabel.trailingAnchor.constraint(equalTo: slider.trailingAnchor),
            durationLabel.bottomAnchor.constraint(equalTo: elapsedLabel.bottomAnchor),

            prevButton.centerYAnchor.constraint(equalTo: elapsedLabel.centerYAnchor),
            prevButton.centerXAnchor.constraint(equalTo: controls.centerXAnchor, constant: -70),
            prevButton.widthAnchor.constraint(equalToConstant: 40),
            prevButton.heightAnchor.constraint(equalToConstant: 40),

            nextButton.centerYAnchor.constraint(equalTo: elapsedLabel.centerYAnchor),
            nextButton.centerXAnchor.constraint(equalTo: controls.centerXAnchor, constant: 70),
            nextButton.widthAnchor.constraint(equalToConstant: 40),
            nextButton.heightAnchor.constraint(equalToConstant: 40)
        ])

        titleLabel.text = card.displayTitle
        subtitleLabel.text = mode == "douyin" ? "抖音" : Theme.name(for: mode)
        platformPill.text = " \(Theme.shortName(for: mode)) "
        prevButton.isHidden = true
        nextButton.isHidden = true
    }

    private func configure(button: UIButton, symbol: String?) {
        if let symbol { button.setImage(UIImage(systemName: symbol), for: .normal) }
        button.tintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        controls.addSubview(button)
    }

    private func buildGestures() {
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped(_:)))
        doubleTap.numberOfTapsRequired = 2
        view.addGestureRecognizer(doubleTap)
    }

    // MARK: - Playback

    private func load(episodeIndex: Int, routeID: String?, autoplay: Bool) {
        self.episodeIndex = episodeIndex
        self.routeID = routeID
        spinner.startAnimating()
        spinner.isHidden = false
        centerPlay.isHidden = true
        errorLabel.isHidden = true
        retryButton.isHidden = true

        CoreAPI.shared.play(mode: mode, id: card.id, episodeIndex: episodeIndex, routeId: routeID) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let session):
                self.apply(session, autoplay: autoplay)
            case .failure(let error):
                self.showError(error.localizedDescription)
            }
        }
    }

    private func apply(_ session: PlaySession, autoplay: Bool) {
        self.session = session
        titleLabel.text = session.title?.isEmpty == false ? session.title : card.displayTitle
        if let subtitle = session.subtitle, !subtitle.isEmpty {
            subtitleLabel.text = subtitle
        }
        platformPill.text = " \(Theme.shortName(for: session.source ?? mode)) "

        if let list = session.episodes, !list.isEmpty {
            episodes = list
        } else if let detail {
            episodes = detail.routes?.first(where: { $0.id == routeID })?.episodes ?? []
        }
        prevButton.isHidden = episodes.count <= 1
        nextButton.isHidden = episodes.count <= 1

        guard let url = CoreAPI.shared.mediaURL(session.streamUrl) else {
            showError("内核没有返回播放地址")
            return
        }

        let headers = session.headers ?? [:]
        var options: [String: Any] = [:]
        if !headers.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = headers
        }
        let asset = AVURLAsset(url: url, options: options)
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 5

        statusObservation = item.observe(\.status, options: [.new, .initial]) { [weak self] item, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.spinner.stopAnimating()
                    self.centerPlay.isHidden = false
                    self.updateDuration()
                    if session.resumePositionSec ?? 0 > 3, let resume = session.resumePositionSec {
                        self.player.seek(to: CMTime(seconds: Double(resume), preferredTimescale: 600))
                    }
                    if autoplay { self.player.play() }
                    self.updatePlayButton()
                case .failed:
                    self.showError(item.error?.localizedDescription ?? "视频加载失败")
                default:
                    break
                }
            }
        }

        playerLayer.videoGravity = (session.isVertical == true) ? .resizeAspectFill : .resizeAspect
        player.replaceCurrentItem(with: item)

        installTimeObserver()
        startProgressTimer()
        scheduleControlsHide()
    }

    private func installTimeObserver() {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main) { [weak self] time in
            guard let self, !self.isSeeking else { return }
            let seconds = CMTimeGetSeconds(time)
            guard seconds.isFinite else { return }
            if self.duration <= 0 { self.updateDuration() }
            self.elapsedLabel.text = Self.timeText(seconds)
            if self.duration > 0 {
                self.slider.value = Float(min(1, max(0, seconds / self.duration)))
            }
        }
    }

    private func updateDuration() {
        let itemDuration = player.currentItem?.duration ?? .zero
        var seconds = CMTimeGetSeconds(itemDuration)
        if !seconds.isFinite || seconds <= 0 {
            seconds = Double(session?.durationSec ?? card.durationSec ?? 0)
        }
        duration = max(0, seconds)
        durationLabel.text = Self.timeText(duration)
    }

    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
            self?.saveProgress()
        }
    }

    private func saveProgress() {
        let current = player.currentTime().seconds
        guard current.isFinite, current > 0 else { return }
        CoreAPI.shared.saveProgress(
            mode: session?.source ?? mode,
            id: card.id,
            episodeIndex: session?.currentEpisodeIndex ?? episodeIndex,
            positionSec: Int(current),
            durationSec: Int(duration),
            card: card
        )
    }

    // MARK: - Actions

    @objc private func closeTapped() {
        saveProgress()
        player.pause()
        if let id = session?.sessionId, !id.isEmpty { CoreAPI.shared.closePlay(id: id) }
        dismiss(animated: true)
    }

    @objc private func playPauseTapped() {
        if player.timeControlStatus == .playing {
            player.pause()
        } else {
            player.play()
        }
        updatePlayButton()
        showControls()
    }

    private func updatePlayButton() {
        let playing = player.timeControlStatus == .playing
        centerPlay.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
    }

    @objc private func prevTapped() {
        guard episodes.count > 1 else { return }
        let index = max(0, (session?.currentEpisodeIndex ?? episodeIndex) - 1)
        load(episodeIndex: index, routeID: routeID, autoplay: true)
    }

    @objc private func nextTapped() {
        guard episodes.count > 1 else { return }
        let index = min(episodes.count - 1, (session?.currentEpisodeIndex ?? episodeIndex) + 1)
        load(episodeIndex: index, routeID: routeID, autoplay: true)
    }

    @objc private func sliderTouchDown() {
        isSeeking = true
    }

    @objc private func sliderChanged() {
        guard duration > 0 else { return }
        elapsedLabel.text = Self.timeText(Double(slider.value) * duration)
    }

    @objc private func sliderTouchUp() {
        guard duration > 0 else { isSeeking = false; return }
        let target = CMTime(seconds: Double(slider.value) * duration, preferredTimescale: 600)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            self?.isSeeking = false
        }
    }

    @objc private func toggleControls() {
        setControls(visible: !controlsVisible)
    }

    @objc private func doubleTapped(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)
        let forward = location.x > view.bounds.midX
        let delta = forward ? 10.0 : -10.0
        let target = CMTime(seconds: max(0, player.currentTime().seconds + delta), preferredTimescale: 600)
        player.seek(to: target)
        showToast(forward ? "快进 10 秒" : "后退 10 秒", in: view)
        showControls()
    }

    @objc private func retryTapped() {
        load(episodeIndex: episodeIndex, routeID: routeID, autoplay: true)
    }

    private func showError(_ message: String) {
        spinner.stopAnimating()
        spinner.isHidden = true
        centerPlay.isHidden = true
        errorLabel.text = message
        errorLabel.isHidden = false
        retryButton.isHidden = false
        showControls(keepVisible: true)
    }

    // MARK: - Controls visibility

    private func setControls(visible: Bool) {
        controlsVisible = visible
        UIView.animate(withDuration: 0.22) {
            self.controls.alpha = visible ? 1 : 0
        }
        if visible { scheduleControlsHide() }
    }

    private func showControls(keepVisible: Bool = false) {
        setControls(visible: true)
        if !keepVisible { scheduleControlsHide() }
    }

    private func scheduleControlsHide() {
        controlsTimer?.invalidate()
        guard errorLabel.isHidden else { return }
        controlsTimer = Timer.scheduledTimer(withTimeInterval: 3.6, repeats: false) { [weak self] _ in
            guard let self, self.player.timeControlStatus == .playing else { return }
            self.setControls(visible: false)
        }
    }

    private static func timeText(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "00:00" }
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }
}

extension PlayerViewController: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Buttons and the slider keep working; only bare taps toggle the chrome.
        let touched = touch.view
        return !(touched is UIControl) && touched?.superview is UIControl == false
    }
}
