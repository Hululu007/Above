import UIKit

enum AppRouter {
    /// Set by the shell; pages use this instead of reaching into a tab bar.
    static var selectTab: ((Int) -> Void)?
    /// The iPad rail can switch the home feed without reaching into the page.
    static var selectPlatform: ((String) -> Void)?
}

/// Root container: one shared background, a hidden system tab bar, six
/// navigation stacks and the floating top pill. Any number of destinations can
/// be pinned; the full set stays alive so hidden pages can still be opened from
/// the resource menu.
final class RootShellViewController: UIViewController {
    private let background = ThemeBackgroundView()
    private let tabs = UITabBarController()
    private var navs: [UINavigationController] = []
    private var navBar: FloatingNavBar!
    private let sidebar = SidebarView()
    private var sidebarLeading: NSLayoutConstraint!
    private var sidebarWidth: NSLayoutConstraint!
    private let revealButton = UIButton(type: .system)
    private var sidebarLayout = false
    private var sidebarCollapsed = UserDefaults.standard.bool(forKey: "Above.sidebar.collapsed")
    private var appliedSidebarState: String?

    override func viewDidLoad() {
        super.viewDidLoad()
        // The background is the only opaque surface. Keeping the controller
        // transparent is important: UIKit's tab transition view otherwise
        // paints its own near-black sheet over every preset.
        view.backgroundColor = .clear
        view.isOpaque = false
        view.layer.backgroundColor = UIColor.clear.cgColor
        overrideUserInterfaceStyle = .unspecified
        applyInterfaceStyle()

        tabs.view.backgroundColor = .clear
        tabs.view.isOpaque = false
        tabs.view.layer.backgroundColor = UIColor.clear.cgColor
        tabs.tabBar.isHidden = true
        addChild(tabs)
        tabs.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tabs.view)
        NSLayoutConstraint.activate([
            tabs.view.topAnchor.constraint(equalTo: view.topAnchor),
            tabs.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabs.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        tabs.didMove(toParent: self)

        // iPad uses MyDouyin's left rail; iPhone keeps the floating pill.
        sidebar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sidebar)
        sidebar.isHidden = true
        sidebar.onSelectPage = { [weak self] index in self?.select(index) }
        sidebar.onSelectPlatform = { [weak self] id in
            AppRouter.selectPlatform?(id)
            self?.select(0)
        }
        sidebar.onShowAllPlatforms = { [weak self] in self?.presentPlatformPanel() }
        sidebar.onCollapse = { [weak self] in self?.setSidebarCollapsed(true) }
        sidebarWidth = sidebar.widthAnchor.constraint(equalToConstant: SidebarView.width)
        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sidebar.topAnchor.constraint(equalTo: view.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            sidebarWidth
        ])
        sidebarLeading = tabs.view.leadingAnchor.constraint(equalTo: view.leadingAnchor)
        sidebarLeading.isActive = true

        revealButton.setImage(UIImage(systemName: "sidebar.right"), for: .normal)
        revealButton.tintColor = Theme.textSecondary
        revealButton.backgroundColor = Theme.elevated
        revealButton.layer.cornerRadius = 10
        revealButton.layer.borderWidth = 0.5
        revealButton.layer.borderColor = Theme.separator.cgColor
        revealButton.isHidden = true
        revealButton.translatesAutoresizingMaskIntoConstraints = false
        revealButton.addTarget(self, action: #selector(revealTapped), for: .touchUpInside)
        view.addSubview(revealButton)
        NSLayoutConstraint.activate([
            revealButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            revealButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            revealButton.widthAnchor.constraint(equalToConstant: 36),
            revealButton.heightAnchor.constraint(equalToConstant: 36)
        ])

        // Put the shared artwork inside the tab controller, above its opaque
        // container background but below the navigation stacks. This keeps the
        // background visible even when UITabBarController recreates its
        // private transition view on selection.
        background.translatesAutoresizingMaskIntoConstraints = false
        tabs.view.insertSubview(background, at: 0)
        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: tabs.view.topAnchor),
            background.leadingAnchor.constraint(equalTo: tabs.view.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: tabs.view.trailingAnchor),
            background.bottomAnchor.constraint(equalTo: tabs.view.bottomAnchor)
        ])

        buildPages()
        buildNavBar()
        updateLayoutMode()

        AppRouter.selectTab = { [weak self] index in
            self?.select(index)
        }
        select(0)

        NotificationCenter.default.addObserver(self, selector: #selector(navPreferencesChanged), name: NavPreferences.changed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appearanceChanged), name: AppearanceStore.changed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(fontChanged), name: FontStore.changed, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // UITabBarController inserts its own transition view between
        // `tabs.view` and the selected navigation controller. Keep every
        // intermediate layer transparent, otherwise the shared gradient is
        // hidden behind a system background and changing a preset looks like
        // nothing happened.
        for sub in tabs.view.subviews where sub !== tabs.tabBar && sub !== background {
            sub.backgroundColor = .clear
            sub.isOpaque = false
            sub.layer.backgroundColor = UIColor.clear.cgColor
        }
        tabs.tabBar.isHidden = true
        tabs.tabBar.alpha = 0
        tabs.tabBar.isUserInteractionEnabled = false
        if tabs.tabBar.superview != nil {
            tabs.tabBar.removeFromSuperview()
        }
        tabs.view.sendSubviewToBack(background)
        clearNavigationContainerBackgrounds()
        updateLayoutMode()
        if navBar != nil { view.bringSubviewToFront(navBar) }
        if sidebarLayout { navBar?.isHidden = true }
        view.bringSubviewToFront(sidebar)
        view.bringSubviewToFront(revealButton)
    }

    /// UINavigationController wraps each page in private container views whose
    /// default background is an opaque system colour on some iOS builds. The
    /// pages themselves are transparent, so clear those wrappers too; otherwise
    /// the chosen background only shows in the safe-area margins.
    private func clearNavigationContainerBackgrounds() {
        for nav in navs {
            for sub in nav.view.subviews where sub !== nav.navigationBar {
                clearContainerBackground(sub, depth: 0)
            }
        }
    }

    private func clearContainerBackground(_ view: UIView, depth: Int) {
        guard depth < 3 else { return }
        if view is UIScrollView || view is UITableView || view is UICollectionView {
            return
        }
        view.backgroundColor = .clear
        view.isOpaque = false
        view.layer.backgroundColor = UIColor.clear.cgColor
        for sub in view.subviews {
            clearContainerBackground(sub, depth: depth + 1)
        }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    private func applyInterfaceStyle() {
        overrideUserInterfaceStyle = AppearanceStore.shared.mode.style
    }

    private func buildPages() {
        let pages: [UIViewController] = [
            HomeViewController(),
            SearchViewController(),
            LibraryViewController(),
            PluginListViewController(),
            MusicViewController(),
            SettingsViewController()
        ]
        navs = pages.map { page in
            let nav = UINavigationController(rootViewController: page)
            nav.view.backgroundColor = .clear
            nav.view.isOpaque = false
            nav.view.layer.backgroundColor = UIColor.clear.cgColor
            page.view.backgroundColor = .clear
            page.view.isOpaque = false
            page.view.layer.backgroundColor = UIColor.clear.cgColor
            nav.setNavigationBarHidden(true, animated: false)
            nav.delegate = self
            configure(nav.navigationBar)
            page.additionalSafeAreaInsets = UIEdgeInsets(top: 56, left: 0, bottom: 0, right: 0)
            return nav
        }
        tabs.viewControllers = navs
        tabs.view.backgroundColor = .clear
        tabs.view.isOpaque = false
        tabs.view.layer.backgroundColor = UIColor.clear.cgColor
    }

    private func buildNavBar() {
        let items = NavPreferences.shared.visibleItems
        navBar?.removeFromSuperview()
        navBar = FloatingNavBar(items: items)
        navBar.onSelect = { [weak self] pageIndex in
            self?.select(pageIndex)
        }
        navBar.menu = makeMenu()
        view.addSubview(navBar)

        let width = min(460, CGFloat(88 + items.count * 62))
        let preferredWidth = navBar.widthAnchor.constraint(equalToConstant: width)
        preferredWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            navBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            navBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 2),
            navBar.heightAnchor.constraint(equalToConstant: 52),
            navBar.widthAnchor.constraint(lessThanOrEqualToConstant: 460),
            navBar.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 12),
            navBar.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -12),
            preferredWidth
        ])
        view.bringSubviewToFront(navBar)
    }

    private func makeMenu() -> UIMenu {
        let installed = UIAction(
            title: "已安装插件",
            image: UIImage(systemName: "square.stack.3d.up")
        ) { [weak self] _ in
            self?.select(3)
        }
        let market = UIAction(
            title: "插件市场",
            image: UIImage(systemName: "storefront")
        ) { [weak self] _ in
            self?.select(3)
        }
        let subscribe = UIAction(
            title: "导入订阅链接",
            image: UIImage(systemName: "link.badge.plus")
        ) { [weak self] _ in
            self?.presentSubscription()
        }
        let settings = UIAction(
            title: "设置",
            image: UIImage(systemName: "gearshape")
        ) { [weak self] _ in
            self?.select(5)
        }
        return UIMenu(title: "资源与订阅", children: [installed, market, subscribe, settings])
    }

    private func select(_ index: Int) {
        guard navs.indices.contains(index) else { return }
        tabs.selectedIndex = index
        navBar?.setSelected(index, animated: true)
        let isRoot = navs[index].viewControllers.count == 1
        navBar?.isHidden = sidebarLayout || !isRoot
        if sidebarLayout { navBar?.isHidden = true }
        sidebar.setSelected(page: index)
        navs[index].setNavigationBarHidden(isRoot, animated: false)
        tabs.tabBar.isHidden = true
    }

    @objc private func navPreferencesChanged() {
        let visible = NavPreferences.shared.visibleItems
        let current = max(0, tabs.selectedIndex)
        // If the current page was just removed from the pill, land on the first
        // visible destination instead of leaving the pill with no active chip.
        let target = visible.contains(where: { $0.pageIndex == current })
            ? current
            : (visible.first?.pageIndex ?? 0)
        buildNavBar()
        sidebar.refresh()
        select(target)
    }

    @objc private func appearanceChanged() {
        applyInterfaceStyle()
        background.refresh()
        navBar?.refreshStyle()
        sidebar.refresh()
        revealButton.backgroundColor = Theme.elevated
        revealButton.layer.borderColor = Theme.separator.cgColor
        configureAllNavigationBars()
    }

    @objc private func fontChanged() {
        // Existing labels keep the UIFont they were created with. Rebuilding the
        // six stacks is the only way to apply a new face everywhere at once.
        let current = max(0, tabs.selectedIndex)
        navs.forEach { $0.view.removeFromSuperview() }
        navs.removeAll()
        buildPages()
        buildNavBar()
        sidebar.refresh()
        select(current)
    }

    private func configureAllNavigationBars() {
        navs.forEach { configure($0.navigationBar) }
    }

    private func updateLayoutMode() {
        let next = traitCollection.horizontalSizeClass == .regular && view.bounds.width >= 760
        let expanded = next && !sidebarCollapsed
        let state = "\(next)-\(expanded)"
        if appliedSidebarState == state { return }
        appliedSidebarState = state
        sidebarLayout = next
        sidebar.isHidden = !expanded
        sidebarWidth.constant = expanded ? SidebarView.width : 0
        sidebarLeading.constant = expanded ? SidebarView.width : 0
        revealButton.isHidden = !next || expanded
        sidebar.refresh()
        for nav in navs {
            nav.additionalSafeAreaInsets.top = next ? 8 : 56
        }
        if let selected = navs[safe: tabs.selectedIndex] {
            let isRoot = selected.viewControllers.count == 1
            navBar?.isHidden = next || !isRoot
        }
        view.setNeedsLayout()
    }

    private func setSidebarCollapsed(_ collapsed: Bool) {
        sidebarCollapsed = collapsed
        UserDefaults.standard.set(collapsed, forKey: "Above.sidebar.collapsed")
        updateLayoutMode()
    }

    @objc private func revealTapped() {
        setSidebarCollapsed(false)
    }

    private func presentPlatformPanel() {
        let sheet = UIAlertController(title: "选择平台", message: nil, preferredStyle: .actionSheet)
        for platform in PlatformCatalog.shared.platforms {
            sheet.addAction(UIAlertAction(title: platform.title, style: .default) { [weak self] _ in
                AppRouter.selectPlatform?(platform.id)
                self?.select(0)
            })
        }
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = sidebar.anchorView
            popover.sourceRect = sidebar.anchorView.bounds
        }
        present(sheet, animated: true)
    }

    private func presentSubscription() {
        let controller = SubscriptionViewController()
        let nav = UINavigationController(rootViewController: controller)
        nav.modalPresentationStyle = .formSheet
        configure(nav.navigationBar)
        present(nav, animated: true)
    }

    private func configure(_ bar: UINavigationBar) {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = Theme.background.withAlphaComponent(0.84)
        appearance.titleTextAttributes = [.foregroundColor: Theme.textPrimary]
        appearance.shadowColor = .clear
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.tintColor = Theme.textPrimary
    }
}

extension RootShellViewController: UINavigationControllerDelegate {
    func navigationController(
        _ navigationController: UINavigationController,
        willShow viewController: UIViewController,
        animated: Bool
    ) {
        guard let index = navs.firstIndex(where: { $0 === navigationController }),
              index == tabs.selectedIndex else { return }
        let isRoot = navigationController.viewControllers.first === viewController
        navBar?.isHidden = sidebarLayout || !isRoot
        navigationController.setNavigationBarHidden(isRoot, animated: animated)
    }
}
