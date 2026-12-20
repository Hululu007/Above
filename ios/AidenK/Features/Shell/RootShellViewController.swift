import UIKit

enum AppRouter {
    /// Set by the shell; pages use this instead of reaching into a tab bar.
    static var selectTab: ((Int) -> Void)?
}

/// Root container: one shared background, a hidden system tab bar, six
/// navigation stacks and the floating top pill.
final class RootShellViewController: UIViewController {
    private let background = ThemeBackgroundView()
    private let tabs = UITabBarController()
    private var navs: [UINavigationController] = []
    private var navBar: FloatingNavBar!

    private let items = ["发现", "搜索", "片库", "资源", "音乐", "我的"]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        overrideUserInterfaceStyle = .dark

        background.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(background)
        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: view.topAnchor),
            background.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            background.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        tabs.view.backgroundColor = .clear
        tabs.view.isOpaque = false
        tabs.tabBar.isHidden = true
        addChild(tabs)
        tabs.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tabs.view)
        NSLayoutConstraint.activate([
            tabs.view.topAnchor.constraint(equalTo: view.topAnchor),
            tabs.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tabs.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tabs.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        tabs.didMove(toParent: self)

        buildPages()
        buildNavBar()

        AppRouter.selectTab = { [weak self] index in
            self?.select(index)
        }
        select(0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        view.bringSubviewToFront(navBar)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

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
            nav.setNavigationBarHidden(true, animated: false)
            nav.delegate = self
            configure(nav.navigationBar)
            page.additionalSafeAreaInsets = UIEdgeInsets(top: 56, left: 0, bottom: 0, right: 0)
            return nav
        }
        tabs.viewControllers = navs
    }

    private func buildNavBar() {
        navBar = FloatingNavBar(titles: items)
        navBar.onSelect = { [weak self] index in
            self?.select(index)
        }
        navBar.menu = makeMenu()
        view.addSubview(navBar)

        let preferredWidth = navBar.widthAnchor.constraint(equalToConstant: 392)
        preferredWidth.priority = .defaultHigh

        NSLayoutConstraint.activate([
            navBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            navBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 2),
            navBar.heightAnchor.constraint(equalToConstant: 52),
            navBar.widthAnchor.constraint(lessThanOrEqualToConstant: 392),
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
        navBar.setSelected(index, animated: true)
        let isRoot = navs[index].viewControllers.count == 1
        navBar.isHidden = !isRoot
        navs[index].setNavigationBarHidden(isRoot, animated: false)
    }

    private func presentSubscription() {
        let controller = SubscriptionViewController()
        let nav = UINavigationController(rootViewController: controller)
        nav.modalPresentationStyle = .formSheet
        nav.overrideUserInterfaceStyle = .dark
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
        navBar.isHidden = !isRoot
        navigationController.setNavigationBarHidden(isRoot, animated: animated)
    }
}
