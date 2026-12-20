import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = Theme.background
        window.overrideUserInterfaceStyle = AppearanceStore.shared.mode.style
        self.window = window
        NotificationCenter.default.addObserver(
            forName: AppearanceStore.changed,
            object: nil,
            queue: .main
        ) { [weak window] _ in
            window?.overrideUserInterfaceStyle = AppearanceStore.shared.mode.style
        }

        let splash = SplashViewController()
        window.rootViewController = splash
        window.makeKeyAndVisible()

        bootCore(into: window)
    }

    private func bootCore(into window: UIWindow) {
        CoreRuntime.shared.start { result in
            switch result {
            case .success(let endpoint):
                CoreAPI.shared.configure(endpoint)
                let root = RootShellViewController()
                root.view.alpha = 0
                window.rootViewController = root
                UIView.animate(withDuration: 0.35) { root.view.alpha = 1 }
            case .failure(let error):
                let failure = StartupFailureViewController(message: error.localizedDescription)
                failure.onRetry = { [weak self] in
                    window.rootViewController = SplashViewController()
                    CoreRuntime.shared.restart { result in
                        switch result {
                        case .success(let endpoint):
                            CoreAPI.shared.configure(endpoint)
                            window.rootViewController = RootShellViewController()
                        case .failure(let error):
                            let again = StartupFailureViewController(message: error.localizedDescription)
                            again.onRetry = failure.onRetry
                            window.rootViewController = again
                        }
                    }
                    _ = self
                }
                window.rootViewController = failure
            }
        }
    }
}

/// Shown until the core answers /health.
final class SplashViewController: UIViewController {
    private let spinner = UIActivityIndicatorView(style: .medium)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background

        let mark = UILabel()
        mark.text = "Above"
        mark.font = Theme.font(ofSize: 40, weight: .black)
        mark.textColor = Theme.textPrimary
        mark.textAlignment = .center

        let subtitle = UILabel()
        subtitle.text = "抖音 · 红果 · 人人影视"
        subtitle.font = Theme.font(ofSize: 13, weight: .medium)
        subtitle.textColor = Theme.textTertiary
        subtitle.textAlignment = .center

        let hint = UILabel()
        hint.text = "正在启动聚合内核…"
        hint.font = Theme.font(ofSize: 12, weight: .regular)
        hint.textColor = Theme.textTertiary
        hint.textAlignment = .center

        spinner.color = Theme.textSecondary
        spinner.startAnimating()

        let stack = UIStackView(arrangedSubviews: [mark, subtitle, UIView(), spinner, hint])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(6, after: mark)
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.widthAnchor.constraint(equalToConstant: 240),
            stack.heightAnchor.constraint(equalToConstant: 220)
        ])
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }
}

final class StartupFailureViewController: UIViewController {
    private let message: String
    var onRetry: (() -> Void)?

    init(message: String) {
        self.message = message
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background

        let title = UILabel()
        title.text = "聚合内核没有启动"
        title.font = Theme.font(ofSize: 20, weight: .bold)
        title.textColor = Theme.textPrimary
        title.textAlignment = .center

        let detail = UILabel()
        detail.text = message
        detail.font = Theme.font(ofSize: 13)
        detail.textColor = Theme.textSecondary
        detail.textAlignment = .center
        detail.numberOfLines = 0

        let retry = UIButton(type: .system)
        retry.setTitle("重新启动", for: .normal)
        retry.titleLabel?.font = Theme.font(ofSize: 15, weight: .semibold)
        retry.setTitleColor(.white, for: .normal)
        retry.backgroundColor = Theme.appAccent
        retry.layer.cornerRadius = 22
        retry.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
        retry.heightAnchor.constraint(equalToConstant: 44).isActive = true
        retry.widthAnchor.constraint(equalToConstant: 160).isActive = true

        let stack = UIStackView(arrangedSubviews: [title, detail, retry])
        stack.axis = .vertical
        stack.spacing = 16
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    @objc private func retryTapped() { onRetry?() }
}

final class RootTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(hex: 0x0C0C10)
        appearance.shadowColor = Theme.separator
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance

        let home = UINavigationController(rootViewController: HomeViewController())
        home.tabBarItem = UITabBarItem(title: "首页", image: UIImage(systemName: "house.fill"), tag: 0)

        let search = UINavigationController(rootViewController: SearchViewController())
        search.tabBarItem = UITabBarItem(title: "搜索", image: UIImage(systemName: "magnifyingglass"), tag: 1)

        let settings = UINavigationController(rootViewController: SettingsViewController())
        settings.tabBarItem = UITabBarItem(title: "我的", image: UIImage(systemName: "person.crop.circle"), tag: 2)

        [home, search, settings].forEach { nav in
            nav.navigationBar.prefersLargeTitles = true
            let bar = UINavigationBarAppearance()
            bar.configureWithOpaqueBackground()
            bar.backgroundColor = Theme.background
            bar.shadowColor = .clear
            bar.titleTextAttributes = [.foregroundColor: Theme.textPrimary]
            bar.largeTitleTextAttributes = [.foregroundColor: Theme.textPrimary]
            nav.navigationBar.standardAppearance = bar
            nav.navigationBar.scrollEdgeAppearance = bar
            nav.navigationBar.tintColor = Theme.textPrimary
        }

        viewControllers = [home, search, settings]
    }
}
