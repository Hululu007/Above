import UIKit

/// The unified home: one screen that mixes all built-in platforms. "全部"
/// interleaves their feeds; picking a platform narrows the same page to that
/// site's real channels.
final class HomeViewController: UIViewController {

    private enum HomeSection {
        case hero(card: MediaCard, kicker: String)
        case rail(key: String, title: String, subtitle: String, items: [MediaCard])
        case grid(key: String, title: String, subtitle: String, items: [MediaCard])
        case notice(key: String, title: String, detail: String, action: String?, mode: String?)
    }

    private var platforms: [AppPlatform] { PlatformCatalog.shared.platforms }

    private var selectedPlatformId: String? = "douyin"
    private var retriedChannels: Set<String> = []
    private var channelsByMode: [String: [ChannelTab]] = [:]
    private var selectedChannel: [String: String] = [:]
    private var pages: [String: FeedPage] = [:]
    private var extraItems: [String: [MediaCard]] = [:]
    private var nextCursor: [String: String] = [:]
    private var hasMore: [String: Bool] = [:]
    private var errors: [String: String] = [:]
    private var loading: Set<String> = []
    private var loadingMore: Set<String> = []
    private var sections: [HomeSection] = []

    private let platformBar = UIScrollView()
    private let platformStack = UIStackView()
    private let channelBar = UIScrollView()
    private let channelStack = UIStackView()
    private var channelBarHeight: NSLayoutConstraint?
    private var platformBarHeight: NSLayoutConstraint?
    private var appliedWide: Bool?
    private var collectionView: UICollectionView!
    private var shortFeed: ShortFeedViewController?
    private let spinner = UIActivityIndicatorView(style: .large)
    private let emptyLabel = UILabel()
    private var didLoad = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "发现"
        navigationItem.largeTitleDisplayMode = .always

        let search = UIBarButtonItem(image: UIImage(systemName: "magnifyingglass"), style: .plain, target: self, action: #selector(openSearch))
        let settings = UIBarButtonItem(image: UIImage(systemName: "person.crop.circle"), style: .plain, target: self, action: #selector(openSettings))
        navigationItem.rightBarButtonItems = [settings, search]

        buildBars()
        buildCollection()

        spinner.color = Theme.textSecondary
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)
        emptyLabel.font = Theme.font(ofSize: 13)
        emptyLabel.textColor = Theme.textTertiary
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.topAnchor.constraint(equalTo: collectionView.topAnchor, constant: 96),
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 12),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40)
        ])

        AppRouter.selectPlatform = { [weak self] id in self?.applyPlatform(id) }
        refreshPlatformBar()
        PlatformCatalog.shared.refresh { [weak self] in
            self?.platformsDidChange()
        }

        NotificationCenter.default.addObserver(self, selector: #selector(authChanged), name: .aidenkAuthChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(platformsChanged), name: .abovePlatformsChanged, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func authChanged() {
        pages.removeAll()
        extraItems.removeAll()
        retriedChannels.removeAll()
        loadAll()
    }

    @objc private func platformsChanged() {
        platformsDidChange()
    }

    /// A plugin was installed or removed: keep the current selection if it
    /// still exists, then pull channels and feeds for anything new.
    private func platformsDidChange() {
        if let id = selectedPlatformId, !platforms.contains(where: { $0.id == id }) {
            selectedPlatformId = nil
        }
        refreshPlatformBar()
        for platform in platforms where !platform.isWeb {
            if channelsByMode[platform.id] == nil {
                loadChannels(for: platform)
            }
            if pages[platform.id] == nil && !loading.contains(platform.id) {
                loadFeed(platform, channel: channel(for: platform), cursor: nil, replace: true)
            }
        }
        rebuild()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateBarLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        if !didLoad {
            didLoad = true
            loadAll()
        }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    // MARK: - Bars

    private func buildBars() {
        platformBar.showsHorizontalScrollIndicator = false
        platformBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(platformBar)
        platformStack.axis = .horizontal
        platformStack.spacing = 8
        platformStack.translatesAutoresizingMaskIntoConstraints = false
        platformBar.addSubview(platformStack)
        let pHeight = platformBar.heightAnchor.constraint(equalToConstant: 46)
        platformBarHeight = pHeight
        NSLayoutConstraint.activate([
            platformBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            platformBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            platformBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pHeight,
            platformStack.leadingAnchor.constraint(equalTo: platformBar.contentLayoutGuide.leadingAnchor, constant: 16),
            platformStack.trailingAnchor.constraint(equalTo: platformBar.contentLayoutGuide.trailingAnchor, constant: -16),
            platformStack.topAnchor.constraint(equalTo: platformBar.contentLayoutGuide.topAnchor, constant: 6),
            platformStack.bottomAnchor.constraint(equalTo: platformBar.contentLayoutGuide.bottomAnchor, constant: -6),
            platformStack.heightAnchor.constraint(equalToConstant: 34)
        ])

        channelBar.showsHorizontalScrollIndicator = false
        channelBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(channelBar)
        channelStack.axis = .horizontal
        channelStack.spacing = 8
        channelStack.translatesAutoresizingMaskIntoConstraints = false
        channelBar.addSubview(channelStack)
        let height = channelBar.heightAnchor.constraint(equalToConstant: 0)
        channelBarHeight = height
        NSLayoutConstraint.activate([
            channelBar.topAnchor.constraint(equalTo: platformBar.bottomAnchor),
            channelBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            channelBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            height,
            channelStack.leadingAnchor.constraint(equalTo: channelBar.contentLayoutGuide.leadingAnchor, constant: 16),
            channelStack.trailingAnchor.constraint(equalTo: channelBar.contentLayoutGuide.trailingAnchor, constant: -16),
            channelStack.topAnchor.constraint(equalTo: channelBar.contentLayoutGuide.topAnchor, constant: 4),
            channelStack.bottomAnchor.constraint(equalTo: channelBar.contentLayoutGuide.bottomAnchor, constant: -4),
            channelStack.heightAnchor.constraint(equalToConstant: 30)
        ])
    }

    private func buildCollection() {
        let layout = makeLayout()
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.showsVerticalScrollIndicator = false
        collectionView.delaysContentTouches = false
        collectionView.allowsSelection = true
        collectionView.contentInset = UIEdgeInsets(top: 4, left: 0, bottom: 32, right: 0)
        collectionView.register(PosterCell.self, forCellWithReuseIdentifier: PosterCell.reuseID)
        collectionView.register(HeroCell.self, forCellWithReuseIdentifier: HeroCell.reuseID)
        collectionView.register(NoticeCell.self, forCellWithReuseIdentifier: NoticeCell.reuseID)
        collectionView.register(SectionHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: SectionHeaderView.reuseID)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)

        let refresh = UIRefreshControl()
        refresh.tintColor = Theme.textSecondary
        refresh.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        collectionView.refreshControl = refresh

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: channelBar.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func makeLayout() -> UICollectionViewCompositionalLayout {
        UICollectionViewCompositionalLayout { [weak self] index, environment in
            guard let self, let section = self.sections[safe: index] else { return nil }
            switch section {
            case .hero:
                let available = max(environment.container.effectiveContentSize.width - 32, 1)
                let heroHeight = min(460, max(190, available * 9 / 16))
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(heroHeight)), subitems: [item])
                let layout = NSCollectionLayoutSection(group: group)
                layout.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 10, trailing: 16)
                return layout

            case .rail:
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(138), heightDimension: .fractionalHeight(1)))
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .absolute(138), heightDimension: .absolute(272)), subitems: [item])
                let layout = NSCollectionLayoutSection(group: group)
                layout.interGroupSpacing = 10
                layout.orthogonalScrollingBehavior = .continuous
                layout.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 14, trailing: 16)
                layout.boundarySupplementaryItems = [self.headerItem()]
                return layout

            case .grid:
                let columns: CGFloat = environment.container.effectiveContentSize.width > 700 ? 5 : 3
                let spacing: CGFloat = 10
                let width = (environment.container.effectiveContentSize.width - 32 - spacing * (columns - 1)) / columns
                let height = width * 1.5 + 60
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(height)), subitem: item, count: Int(columns))
                group.interItemSpacing = .fixed(spacing)
                let layout = NSCollectionLayoutSection(group: group)
                layout.interGroupSpacing = 16
                layout.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16)
                layout.boundarySupplementaryItems = [self.headerItem()]
                return layout

            case .notice:
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(96)))
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(96)), subitems: [item])
                let layout = NSCollectionLayoutSection(group: group)
                layout.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 16, bottom: 10, trailing: 16)
                return layout
            }
        }
    }

    private func headerItem() -> NSCollectionLayoutBoundarySupplementaryItem {
        NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(42)),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
    }

    // MARK: - Data

    private var selectedPlatform: AppPlatform? {
        guard let selectedPlatformId else { return nil }
        return platforms.first { $0.id == selectedPlatformId }
    }

    private func channel(for platform: AppPlatform) -> String {
        if let chosen = selectedChannel[platform.id] { return chosen }
        if let first = channelsByMode[platform.id]?.first?.id { return first }
        return platform.defaultChannel
    }

    private func loadAll() {
        errors.removeAll()
        for platform in platforms where !platform.isWeb {
            loadFeed(platform, channel: channel(for: platform), cursor: nil, replace: true)
        }
    }

    private func loadFeed(_ platform: AppPlatform, channel: String, cursor: String?, replace: Bool) {
        guard !platform.isWeb else { return }
        loading.insert(platform.id)
        updateStatus()
        CoreAPI.shared.feed(mode: platform.id, channel: channel, cursor: cursor) { [weak self] result in
            guard let self else { return }
            self.loading.remove(platform.id)
            switch result {
            case .success(let page):
                if replace {
                    self.pages[platform.id] = page
                    self.extraItems[platform.id] = []
                }
                self.nextCursor[platform.id] = page.nextCursor
                self.hasMore[platform.id] = page.hasMore ?? false
                self.errors[platform.id] = nil
            case .failure(let error):
                if replace { self.pages[platform.id] = nil }
                self.errors[platform.id] = error.localizedDescription
                if replace, platform.isPlugin, !self.retriedChannels.contains(platform.id),
                   let first = self.channelsByMode[platform.id]?.first?.id, first != channel {
                    self.retriedChannels.insert(platform.id)
                    self.loadFeed(platform, channel: first, cursor: nil, replace: true)
                    return
                }
            }
            self.rebuild()
        }
    }

    private func loadMoreIfNeeded() {
        guard let platform = selectedPlatform else { return }
        guard !loadingMore.contains(platform.id), hasMore[platform.id] == true else { return }
        guard let cursor = nextCursor[platform.id], !cursor.isEmpty else { return }
        let channel = channel(for: platform)
        loadingMore.insert(platform.id)
        CoreAPI.shared.feed(mode: platform.id, channel: channel, cursor: cursor) { [weak self] result in
            guard let self else { return }
            self.loadingMore.remove(platform.id)
            if case .success(let page) = result {
                self.extraItems[platform.id, default: []].append(contentsOf: page.items ?? [])
                self.nextCursor[platform.id] = page.nextCursor
                self.hasMore[platform.id] = page.hasMore ?? false
                self.rebuild()
            }
        }
    }

    private func loadChannels(for platform: AppPlatform) {
        guard !platform.isWeb else { return }
        guard channelsByMode[platform.id] == nil else {
            rebuildChannelBar()
            return
        }
        CoreAPI.shared.channels(mode: platform.id) { [weak self] result in
            guard let self else { return }
            if case .success(let channels) = result {
                let usable = channels.filter { channel in
                    guard let kind = channel.kind else { return true }
                    return kind == "short_feed" || kind == "grid" || kind == "shelves" || kind == "live"
                }
                self.channelsByMode[platform.id] = usable
                if let current = self.selectedChannel[platform.id], !usable.contains(where: { $0.id == current }),
                   let first = usable.first?.id {
                    self.selectedChannel[platform.id] = first
                    if self.pages[platform.id] == nil {
                        self.loadFeed(platform, channel: first, cursor: nil, replace: true)
                    }
                }
            }
            self.rebuildChannelBar()
        }
    }

    private func rebuild() {
        var next: [HomeSection] = []
        if let platform = selectedPlatform {
            if let page = pages[platform.id] {
                let items = (page.items ?? []) + (extraItems[platform.id] ?? [])
                let shelves = (page.shelves ?? []).filter { !($0.items ?? []).isEmpty }
                if let hero = page.hero ?? items.first {
                    next.append(.hero(card: hero, kicker: "\(platform.title) · \(channelTitle(for: platform))"))
                }
                for (index, shelf) in shelves.enumerated() {
                    next.append(.rail(key: "shelf-\(platform.id)-\(index)", title: shelf.title ?? "推荐", subtitle: "", items: shelf.items ?? []))
                }
                if !items.isEmpty {
                    next.append(.grid(key: "grid-\(platform.id)", title: "\(platform.title) · \(channelTitle(for: platform))", subtitle: "共 \(items.count) 个", items: items))
                } else if shelves.isEmpty {
                    next.append(.notice(key: "empty-\(platform.id)", title: "这里还没有内容", detail: errors[platform.id] ?? "换个频道试试，或稍后下拉刷新。", action: "刷新", mode: nil))
                }
            } else if let error = errors[platform.id] {
                next.append(.notice(key: "error-\(platform.id)", title: "\(platform.title) 加载失败", detail: error, action: "重试", mode: platform.id))
            }
        } else {
            var rails: [[MediaCard]] = []
            var featured: (MediaCard, String)?
            for platform in platforms where !platform.isWeb {
                guard let page = pages[platform.id] else { continue }
                let items = (page.items ?? []) + (extraItems[platform.id] ?? [])
                let shelfItems = (page.shelves ?? []).flatMap { $0.items ?? [] }
                let all = items + shelfItems
                if featured == nil, let hero = page.hero ?? items.first {
                    featured = (hero, platform.title)
                }
                if !all.isEmpty {
                    rails.append(all)
                    next.append(.rail(key: "rail-\(platform.id)", title: "\(platform.title) · \(platform.tagline)", subtitle: "", items: Array(all.prefix(14))))
                } else if platform.id == "douyin" {
                    next.append(.notice(
                        key: "notice-douyin-empty",
                        title: "抖音需要登录",
                        detail: "未登录时推荐流基本为空。扫码或导入 Cookie 后就能看到真实内容。",
                        action: "去登录",
                        mode: "douyin"
                    ))
                }
            }
            if let featured {
                next.insert(.hero(card: featured.0, kicker: "本周精选 · \(featured.1)"), at: 0)
            }
            let mixed = interleave(rails, limit: 36)
            if !mixed.isEmpty {
                next.append(.grid(key: "grid-mixed", title: "为你推荐", subtitle: "多平台混排", items: mixed))
            }
            for platform in platforms {
                if let error = errors[platform.id], pages[platform.id] == nil {
                    let isLogin = error.contains("登录") || error.contains("Cookie") || error.contains("登录后")
                    next.append(.notice(
                        key: "notice-\(platform.id)",
                        title: isLogin ? "\(platform.title) 需要登录" : "\(platform.title) 暂时不可用",
                        detail: error,
                        action: isLogin ? "去登录" : "重试",
                        mode: platform.id
                    ))
                }
            }
            if next.isEmpty, !loading.isEmpty {
                next.append(.notice(key: "loading", title: "正在聚合各平台", detail: "第一次启动需要一点时间…", action: nil, mode: nil))
            }
        }
        sections = next
        collectionView.reloadData()
        updateStatus()
        updateShortFeed()
    }

    /// Douyin/TikTok's `short_feed` channels are rendered as a vertical
    /// full-screen pager, while every other channel keeps the browse grid.
    private func updateShortFeed() {
        guard let platform = selectedPlatform,
              let page = pages[platform.id],
              let items = shortFeedItems(platform: platform, page: page),
              !items.isEmpty else {
            removeShortFeed()
            return
        }
        if let feed = shortFeed, feed.mode == platform.id {
            feed.update(cards: items)
        } else {
            removeShortFeed()
            let feed = ShortFeedViewController(mode: platform.id, cards: items)
            addChild(feed)
            feed.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(feed.view)
            NSLayoutConstraint.activate([
                feed.view.topAnchor.constraint(equalTo: collectionView.topAnchor),
                feed.view.leadingAnchor.constraint(equalTo: collectionView.leadingAnchor),
                feed.view.trailingAnchor.constraint(equalTo: collectionView.trailingAnchor),
                feed.view.bottomAnchor.constraint(equalTo: collectionView.bottomAnchor)
            ])
            feed.didMove(toParent: self)
            shortFeed = feed
        }
        collectionView.isHidden = true
        spinner.stopAnimating()
        spinner.isHidden = true
        emptyLabel.isHidden = true
        view.bringSubviewToFront(shortFeed!.view)
    }

    private func shortFeedItems(platform: AppPlatform, page: FeedPage) -> [MediaCard]? {
        let channelID = channel(for: platform)
        let kind = (channelsByMode[platform.id] ?? []).first(where: { $0.id == channelID })?.kind
        let isShortFeed = kind == "short_feed"
            || (kind == nil && (platform.id == "douyin" && channelID == "recommend"))
            || (kind == nil && platform.id == "tiktok" && channelID == "foryou")
        guard isShortFeed else { return nil }
        let items = (page.items ?? []) + (extraItems[platform.id] ?? [])
        return items
    }

    private func removeShortFeed() {
        guard let feed = shortFeed else {
            collectionView.isHidden = false
            return
        }
        feed.willMove(toParent: nil)
        feed.view.removeFromSuperview()
        feed.removeFromParent()
        shortFeed = nil
        collectionView.isHidden = false
    }

    private func interleave(_ lists: [[MediaCard]], limit: Int) -> [MediaCard] {
        var out: [MediaCard] = []
        var seen = Set<String>()
        var index = 0
        while out.count < limit {
            var added = false
            for list in lists {
                if let card = list[safe: index], seen.insert(card.identity).inserted {
                    out.append(card)
                    added = true
                }
                if out.count >= limit { break }
            }
            if !added { break }
            index += 1
        }
        return out
    }

    private func channelTitle(for platform: AppPlatform) -> String {
        let id = channel(for: platform)
        if let tab = (channelsByMode[platform.id] ?? []).first(where: { $0.id == id }) {
            return tab.title
        }
        switch (platform.id, id) {
        case ("douyin", "recommend"): return "推荐"
        case ("hongguo", "recommend"): return "刷剧"
        case ("renren", "home"): return "精选"
        default: return id
        }
    }

    private func updateStatus() {
        let hasContent = sections.contains { section in
            switch section {
            case .hero, .rail, .grid: return true
            case .notice: return false
            }
        }
        if loading.isEmpty {
            spinner.stopAnimating()
        } else {
            spinner.startAnimating()
        }
        spinner.isHidden = hasContent
        emptyLabel.isHidden = hasContent || !loading.isEmpty
        collectionView.refreshControl?.endRefreshing()
    }

    // MARK: - Bars content

    private func refreshPlatformBar() {
        platformStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        platformBar.isHidden = usesSidebar
        let allSelected = selectedPlatform == nil
        platformStack.addArrangedSubview(makeChip(title: "全部", selected: allSelected, accent: Theme.appAccent, target: self, action: #selector(selectAllPlatforms)))
        for platform in platforms {
            let chip = makeChip(title: platform.title, selected: selectedPlatform?.id == platform.id, accent: platform.accent, target: self, action: #selector(selectPlatform(_:)))
            chip.accessibilityIdentifier = platform.id
            platformStack.addArrangedSubview(chip)
        }
        rebuildChannelBar()
    }

    private func rebuildChannelBar() {
        channelStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let wide = usesSidebar
        if wide {
            channelStack.addArrangedSubview(makeModeChip())
        }
        guard let platform = selectedPlatform else {
            let show = wide
            channelBarHeight?.constant = show ? 38 : 0
            channelBar.isHidden = !show
            return
        }
        let channels = channelsByMode[platform.id] ?? []
        channelBarHeight?.constant = (channels.isEmpty && !wide) ? 0 : 38
        channelBar.isHidden = channels.isEmpty && !wide
        for tab in channels {
            let selected = channel(for: platform) == tab.id
            channelStack.addArrangedSubview(makeChip(title: tab.title, selected: selected, accent: platform.accent, target: self, action: #selector(selectChannel(_:))))
            channelStack.arrangedSubviews.last?.accessibilityIdentifier = tab.id
        }
    }

    private var usesSidebar: Bool {
        // After the 250pt rail is subtracted, the content view is only ~570pt
        // wide on an iPad. Gate on the regular size class, not the old 760pt.
        traitCollection.horizontalSizeClass == .regular && view.bounds.width >= 500
    }

    private func updateBarLayout() {
        let wide = usesSidebar
        guard appliedWide != wide else { return }
        appliedWide = wide
        platformBarHeight?.constant = wide ? 0 : 46
        platformBar.isHidden = wide
        rebuildChannelBar()
    }

    private func makeModeChip() -> UIButton {
        let platform = selectedPlatform
        let button = UIButton(type: .system)
        var config = UIButton.Configuration.gray()
        config.title = platform?.title ?? "全部平台"
        config.image = UIImage(systemName: "chevron.down")
        config.imagePlacement = .trailing
        config.imagePadding = 6
        config.baseForegroundColor = Theme.textPrimary
        config.background.backgroundColor = Theme.elevated
        config.background.strokeColor = Theme.separator
        config.background.strokeWidth = 0.5
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 10)
        button.configuration = config
        button.titleLabel?.font = Theme.exactFont(ofSize: 13, weight: .semibold)
        button.showsMenuAsPrimaryAction = true
        button.menu = platformMenu()
        return button
    }

    private func platformMenu() -> UIMenu {
        var actions: [UIAction] = []
        for platform in platforms {
            actions.append(UIAction(title: platform.title,
                                    image: UIImage(systemName: "play.rectangle"),
                                    state: selectedPlatform?.id == platform.id ? .on : .off) { [weak self] _ in
                self?.applyPlatform(platform.id)
            })
        }
        return UIMenu(title: "切换平台", children: actions)
    }

    private func applyPlatform(_ id: String) {
        guard let platform = platforms.first(where: { $0.id == id }) else { return }
        if let url = platform.webURL {
            let controller = WebPlatformViewController(title: platform.title, url: url, accent: platform.accent)
            let nav = UINavigationController(rootViewController: controller)
            nav.modalPresentationStyle = .pageSheet
            present(nav, animated: true)
            return
        }
        selectedPlatformId = platform.id
        selectedChannel[platform.id] = selectedChannel[platform.id] ?? platform.defaultChannel
        refreshPlatformBar()
        loadChannels(for: platform)
        sections = []
        collectionView.reloadData()
        if pages[platform.id] == nil {
            loadFeed(platform, channel: channel(for: platform), cursor: nil, replace: true)
        } else {
            rebuild()
        }
    }

    @objc private func selectAllPlatforms() {
        selectedPlatformId = nil
        refreshPlatformBar()
        sections = []
        collectionView.reloadData()
        if pages.isEmpty { loadAll() } else { rebuild() }
    }

    @objc private func selectPlatform(_ sender: UIButton) {
        guard let id = sender.accessibilityIdentifier,
              let platform = platforms.first(where: { $0.id == id }) else { return }
        if let url = platform.webURL {
            let controller = WebPlatformViewController(title: platform.title, url: url, accent: platform.accent)
            let nav = UINavigationController(rootViewController: controller)
            nav.modalPresentationStyle = .pageSheet
            present(nav, animated: true)
            return
        }
        applyPlatform(platform.id)
    }

    @objc private func selectChannel(_ sender: UIButton) {
        guard let platform = selectedPlatform, let channelID = sender.accessibilityIdentifier else { return }
        selectedChannel[platform.id] = channelID
        rebuildChannelBar()
        pages[platform.id] = nil
        extraItems[platform.id] = []
        loadFeed(platform, channel: channelID, cursor: nil, replace: true)
    }

    @objc private func pullToRefresh() {
        if let platform = selectedPlatform {
            loadFeed(platform, channel: channel(for: platform), cursor: nil, replace: true)
        } else {
            loadAll()
        }
    }

    @objc private func openSearch() {
        AppRouter.selectTab?(1)
    }

    @objc private func openSettings() {
        AppRouter.selectTab?(5)
    }

    private func openDetail(mode: String, card: MediaCard) {
        let detail = DetailViewController(mode: mode, card: card)
        navigationController?.pushViewController(detail, animated: true)
    }

    private func handleNotice(mode: String?, action: String?) {
        if action == "去登录", let mode {
            let login = LoginViewController(mode: mode)
            let nav = UINavigationController(rootViewController: login)
            present(nav, animated: true)
            return
        }
        if let platform = selectedPlatform {
            loadFeed(platform, channel: channel(for: platform), cursor: nil, replace: true)
        } else {
            loadAll()
        }
    }
}

// MARK: - Collection

extension HomeViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        guard let item = sections[safe: section] else { return 0 }
        switch item {
        case .hero, .notice: return 1
        case .rail(_, _, _, let items): return items.count
        case .grid(_, _, _, let items): return items.count
        }
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let section = sections[safe: indexPath.section] else { return UICollectionViewCell() }
        switch section {
        case .hero(let card, let kicker):
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: HeroCell.reuseID, for: indexPath) as! HeroCell
            cell.configure(card: card, kicker: kicker)
            return cell
        case .rail(_, _, _, let items), .grid(_, _, _, let items):
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PosterCell.reuseID, for: indexPath) as! PosterCell
            if let card = items[safe: indexPath.item] { cell.configure(card: card) }
            return cell
        case .notice(_, let title, let detail, let action, let mode):
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: NoticeCell.reuseID, for: indexPath) as! NoticeCell
            cell.configure(title: title, detail: detail, action: action) { [weak self] in
                self?.handleNotice(mode: mode, action: action)
            }
            return cell
        }
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: SectionHeaderView.reuseID, for: indexPath) as! SectionHeaderView
        if let section = sections[safe: indexPath.section] {
            switch section {
            case .rail(_, let title, let subtitle, _): header.configure(title: title, subtitle: subtitle)
            case .grid(_, let title, let subtitle, _): header.configure(title: title, subtitle: subtitle)
            default: header.configure(title: "")
            }
        }
        return header
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: false)
        guard let section = sections[safe: indexPath.section] else { return }
        switch section {
        case .hero(let card, _):
            openDetail(mode: card.source, card: card)
        case .rail(_, _, _, let items), .grid(_, _, _, let items):
            if let card = items[safe: indexPath.item] {
                openDetail(mode: card.source, card: card)
            }
        case .notice:
            if let cell = collectionView.cellForItem(at: indexPath) as? NoticeCell {
                cell.performAction()
            }
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard scrollView.isDragging || scrollView.isDecelerating else { return }
        let offset = scrollView.contentOffset.y + scrollView.bounds.height
        if offset > scrollView.contentSize.height - 400 {
            loadMoreIfNeeded()
        }
    }
}

/// A full-width message with an optional button: login prompts, empty states,
/// per-platform failures.
final class NoticeCell: UICollectionViewCell {
    static let reuseID = "NoticeCell"

    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private var action: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = Theme.elevated
        contentView.layer.cornerRadius = Theme.corner
        contentView.layer.cornerCurve = .continuous

        titleLabel.font = Theme.font(ofSize: 15, weight: .semibold)
        titleLabel.textColor = Theme.textPrimary
        detailLabel.font = Theme.font(ofSize: 12)
        detailLabel.textColor = Theme.textTertiary
        detailLabel.numberOfLines = 2

        actionButton.titleLabel?.font = Theme.font(ofSize: 12, weight: .semibold)
        actionButton.setTitleColor(.white, for: .normal)
        actionButton.backgroundColor = Theme.appAccent
        actionButton.layer.cornerRadius = 14
        actionButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 14, bottom: 6, right: 14)
        actionButton.addTarget(self, action: #selector(tapped), for: .touchUpInside)

        let textStack = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        textStack.axis = .vertical
        textStack.spacing = 4

        let row = UIStackView(arrangedSubviews: [textStack, actionButton])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            row.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            actionButton.heightAnchor.constraint(equalToConstant: 30)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, detail: String, action: String?, handler: @escaping () -> Void) {
        titleLabel.text = title
        detailLabel.text = detail
        actionButton.setTitle(action, for: .normal)
        actionButton.isHidden = action == nil
        self.action = handler
    }

    @objc private func tapped() { action?() }

    func performAction() { action?() }
}
