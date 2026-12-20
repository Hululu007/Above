import UIKit

/// A work's page: backdrop, metadata, description and its episode list. The
/// same screen serves a 抖音 clip, a 红果 drama and a 人人影视 series.
final class DetailViewController: UIViewController {
    private let mode: String
    private let card: MediaCard
    private var detail: Detail?
    private var episodes: [Episode] = []
    private var routeID: String?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let backdrop = UIImageView()
    private let gradient = CAGradientLayer()
    private let titleLabel = UILabel()
    private let metaLabel = UILabel()
    private let tagLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let playButton = UIButton(type: .system)
    private let episodesTitle = UILabel()
    private let episodesScroll = UIScrollView()
    private let episodesStack = UIStackView()
    private let relatedTitle = UILabel()
    private let relatedScroll = UIScrollView()
    private let relatedStack = UIStackView()
    private let loader = UIActivityIndicatorView(style: .medium)

    init(mode: String, card: MediaCard) {
        self.mode = mode
        self.card = card
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.layer.backgroundColor = UIColor.clear.cgColor
        title = Theme.shortName(for: mode)
        navigationItem.largeTitleDisplayMode = .never

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.contentInsetAdjustmentBehavior = .never
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        contentStack.axis = .vertical
        contentStack.spacing = 14
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        backdrop.contentMode = .scaleAspectFill
        backdrop.clipsToBounds = true
        backdrop.backgroundColor = Theme.card
        backdrop.layer.addSublayer(gradient)
        gradient.colors = [UIColor(white: 0, alpha: 0.1).cgColor, Theme.background.cgColor]
        gradient.locations = [0.45, 1]

        let topSpacer = UIView()
        topSpacer.translatesAutoresizingMaskIntoConstraints = false
        topSpacer.heightAnchor.constraint(equalToConstant: 250).isActive = true
        topSpacer.addSubview(backdrop)
        backdrop.pinToEdges(of: topSpacer)
        contentStack.addArrangedSubview(topSpacer)

        let body = UIStackView()
        body.axis = .vertical
        body.spacing = 12
        body.isLayoutMarginsRelativeArrangement = true
        body.layoutMargins = UIEdgeInsets(top: 0, left: 20, bottom: 40, right: 20)
        contentStack.addArrangedSubview(body)

        titleLabel.font = Theme.font(ofSize: 25, weight: .heavy)
        titleLabel.textColor = Theme.textPrimary
        titleLabel.numberOfLines = 2

        metaLabel.font = Theme.font(ofSize: 13, weight: .medium)
        metaLabel.textColor = Theme.textSecondary
        metaLabel.numberOfLines = 2

        tagLabel.font = Theme.font(ofSize: 12)
        tagLabel.textColor = Theme.textTertiary
        tagLabel.numberOfLines = 2

        playButton.setTitle("  立即播放", for: .normal)
        playButton.setImage(UIImage(systemName: "play.fill"), for: .normal)
        playButton.titleLabel?.font = Theme.font(ofSize: 16, weight: .bold)
        playButton.tintColor = .white
        playButton.setTitleColor(.white, for: .normal)
        playButton.backgroundColor = Theme.accent(for: mode)
        playButton.layer.cornerRadius = 23
        playButton.layer.cornerCurve = .continuous
        playButton.heightAnchor.constraint(equalToConstant: 46).isActive = true
        playButton.addTarget(self, action: #selector(playTapped), for: .touchUpInside)

        descriptionLabel.font = Theme.font(ofSize: 14)
        descriptionLabel.textColor = Theme.textSecondary
        descriptionLabel.numberOfLines = 0
        descriptionLabel.text = card.subtitle

        episodesTitle.text = "选集"
        episodesTitle.font = Theme.font(ofSize: 17, weight: .bold)
        episodesTitle.textColor = Theme.textPrimary

        episodesScroll.showsHorizontalScrollIndicator = false
        episodesScroll.translatesAutoresizingMaskIntoConstraints = false
        episodesScroll.heightAnchor.constraint(equalToConstant: 40).isActive = true
        episodesStack.axis = .horizontal
        episodesStack.spacing = 8
        episodesStack.translatesAutoresizingMaskIntoConstraints = false
        episodesScroll.addSubview(episodesStack)
        NSLayoutConstraint.activate([
            episodesStack.leadingAnchor.constraint(equalTo: episodesScroll.leadingAnchor),
            episodesStack.trailingAnchor.constraint(equalTo: episodesScroll.trailingAnchor),
            episodesStack.topAnchor.constraint(equalTo: episodesScroll.topAnchor),
            episodesStack.bottomAnchor.constraint(equalTo: episodesScroll.bottomAnchor),
            episodesStack.heightAnchor.constraint(equalTo: episodesScroll.heightAnchor)
        ])

        relatedTitle.text = "相关推荐"
        relatedTitle.font = Theme.font(ofSize: 17, weight: .bold)
        relatedTitle.textColor = Theme.textPrimary

        relatedScroll.showsHorizontalScrollIndicator = false
        relatedScroll.translatesAutoresizingMaskIntoConstraints = false
        relatedScroll.heightAnchor.constraint(equalToConstant: 200).isActive = true
        relatedStack.axis = .horizontal
        relatedStack.spacing = 10
        relatedStack.translatesAutoresizingMaskIntoConstraints = false
        relatedScroll.addSubview(relatedStack)
        NSLayoutConstraint.activate([
            relatedStack.leadingAnchor.constraint(equalTo: relatedScroll.leadingAnchor),
            relatedStack.trailingAnchor.constraint(equalTo: relatedScroll.trailingAnchor),
            relatedStack.topAnchor.constraint(equalTo: relatedScroll.topAnchor),
            relatedStack.bottomAnchor.constraint(equalTo: relatedScroll.bottomAnchor),
            relatedStack.heightAnchor.constraint(equalTo: relatedScroll.heightAnchor)
        ])

        body.addArrangedSubview(titleLabel)
        body.addArrangedSubview(metaLabel)
        body.addArrangedSubview(tagLabel)
        body.addArrangedSubview(playButton)
        body.addArrangedSubview(descriptionLabel)
        body.addArrangedSubview(episodesTitle)
        body.addArrangedSubview(episodesScroll)
        body.addArrangedSubview(relatedTitle)
        body.addArrangedSubview(relatedScroll)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        loader.color = Theme.textSecondary
        loader.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loader)
        NSLayoutConstraint.activate([
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        episodesTitle.isHidden = true
        episodesScroll.isHidden = true
        relatedTitle.isHidden = true
        relatedScroll.isHidden = true

        applyCard()
        loadDetail()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = backdrop.bounds
        CATransaction.commit()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    private func applyCard() {
        backdrop.setImage(CoreAPI.shared.imageURL(raw: card.cover, source: card.source))
        titleLabel.text = card.displayTitle
        var meta: [String] = [Theme.name(for: card.source)]
        if let total = card.totalEpisodes, total > 1 { meta.append("全 \(total) 集") }
        if let score = card.score, !score.isEmpty { meta.append("评分 \(score)") }
        if let author = card.author, !author.isEmpty { meta.append(author) }
        metaLabel.text = meta.joined(separator: "  ·  ")
        playButton.setTitle((card.source == "douyin" || card.aspect == "9:16") ? "  播放视频" : "  从第 1 集播放", for: .normal)
    }

    private func loadDetail() {
        loader.startAnimating()
        CoreAPI.shared.detail(mode: mode, id: card.id) { [weak self] result in
            guard let self else { return }
            self.loader.stopAnimating()
            switch result {
            case .success(let detail):
                self.apply(detail)
            case .failure(let error):
                showToast(error.localizedDescription, in: self.view)
            }
        }
    }

    private func apply(_ detail: Detail) {
        self.detail = detail
        if let summary = detail.description, !summary.isEmpty {
            descriptionLabel.text = summary
        }
        var meta: [String] = [Theme.name(for: mode)]
        if let year = detail.year, !year.isEmpty { meta.append(year) }
        if let area = detail.area, !area.isEmpty { meta.append(area) }
        let shownCard = detail.card ?? card
        if let total = shownCard.totalEpisodes, total > 1 {
            meta.append("全 \(total) 集")
        }
        if let score = card.score, !score.isEmpty { meta.append("评分 \(score)") }
        if let actors = detail.actors, !actors.isEmpty {
            meta.append(actors.prefix(3).joined(separator: " / "))
        }
        metaLabel.text = meta.joined(separator: "  ·  ")

        if let tags = detail.tags, !tags.isEmpty {
            tagLabel.text = tags.prefix(8).map { "#\($0)" }.joined(separator: "  ")
            tagLabel.isHidden = false
        } else {
            tagLabel.isHidden = true
        }

        let routes = detail.routes ?? []
        let route = routes.first(where: { $0.id == detail.resumeRouteId }) ?? routes.first
        routeID = route?.id
        episodes = route?.episodes ?? []
        let resume = detail.resumeEpisodeIndex ?? 0
        if episodes.count > 1 {
            playButton.setTitle("  继续观看 · 第 \(min(resume + 1, episodes.count)) 集", for: .normal)
            buildEpisodes()
            episodesTitle.isHidden = false
            episodesScroll.isHidden = false
        } else if episodes.count == 1 {
            episodesTitle.isHidden = true
            episodesScroll.isHidden = true
        }

        if let related = detail.related, !related.isEmpty {
            buildRelated(related)
            relatedTitle.isHidden = false
            relatedScroll.isHidden = false
        }
    }

    private func buildEpisodes() {
        episodesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for episode in episodes.prefix(200) {
            let button = UIButton(type: .custom)
            button.setTitle("\(episode.index + 1)", for: .normal)
            button.titleLabel?.font = Theme.font(ofSize: 13, weight: .medium)
            button.setTitleColor(Theme.textPrimary, for: .normal)
            button.backgroundColor = Theme.chip
            button.layer.cornerRadius = 8
            button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 13, bottom: 6, right: 13)
            button.heightAnchor.constraint(equalToConstant: 34).isActive = true
            button.addTarget(self, action: #selector(episodeTapped(_:)), for: .touchUpInside)
            button.tag = episode.index
            episodesStack.addArrangedSubview(button)
        }
    }

    private func buildRelated(_ related: [MediaCard]) {
        relatedStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for item in related.prefix(12) {
            let container = UIView()
            container.translatesAutoresizingMaskIntoConstraints = false
            container.widthAnchor.constraint(equalToConstant: 112).isActive = true

            let image = UIImageView()
            image.contentMode = .scaleAspectFill
            image.clipsToBounds = true
            image.layer.cornerRadius = 10
            image.layer.cornerCurve = .continuous
            image.backgroundColor = Theme.card
            image.translatesAutoresizingMaskIntoConstraints = false
            image.setImage(CoreAPI.shared.imageURL(raw: item.cover, source: item.source))
            container.addSubview(image)

            let label = UILabel()
            label.text = item.displayTitle
            label.font = Theme.font(ofSize: 11, weight: .medium)
            label.textColor = Theme.textSecondary
            label.numberOfLines = 2
            label.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(label)

            NSLayoutConstraint.activate([
                image.topAnchor.constraint(equalTo: container.topAnchor),
                image.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                image.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                image.heightAnchor.constraint(equalTo: container.widthAnchor, multiplier: 1.4),
                label.topAnchor.constraint(equalTo: image.bottomAnchor, constant: 5),
                label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                label.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])

            let tap = UITapGestureRecognizer(target: self, action: #selector(relatedTapped(_:)))
            container.addGestureRecognizer(tap)
            container.tag = relatedStack.arrangedSubviews.count
            relatedStack.addArrangedSubview(container)
        }
        self.relatedCards = Array(related.prefix(12))
    }

    private var relatedCards: [MediaCard] = []

    @objc private func relatedTapped(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag, let item = relatedCards[safe: index] else { return }
        navigationController?.pushViewController(DetailViewController(mode: item.source, card: item), animated: true)
    }

    @objc private func playTapped() {
        let index = detail?.resumeEpisodeIndex ?? 0
        startPlayback(episodeIndex: index)
    }

    @objc private func episodeTapped(_ sender: UIButton) {
        startPlayback(episodeIndex: sender.tag)
    }

    private func startPlayback(episodeIndex: Int) {
        let player = PlayerViewController(mode: mode, card: card, detail: detail, episodeIndex: episodeIndex, routeID: routeID)
        player.modalPresentationStyle = .fullScreen
        present(player, animated: true)
    }
}
