import UIKit
import WebKit

/// Official mobile site in a native chrome. Used for platforms without a core
/// mode: the site keeps its own login, cookies and player, while the app owns
/// the title bar, navigation and share sheet.
final class WebPlatformViewController: UIViewController {
    private let webView: WKWebView
    private let progress = UIProgressView(progressViewStyle: .bar)
    private let titleLabel = UILabel()
    private let host: URL
    private let accent: UIColor
    private var observations: [NSKeyValueObservation] = []

    init(title: String, url: URL, accent: UIColor) {
        self.host = url
        self.accent = accent
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        webView = WKWebView(frame: .zero, configuration: config)
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        overrideUserInterfaceStyle = .unspecified

        titleLabel.text = title
        titleLabel.font = Theme.font(ofSize: 17, weight: .semibold)
        titleLabel.textColor = Theme.textPrimary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        navigationItem.titleView = titleLabel

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"),
            style: .plain,
            target: self,
            action: #selector(close)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "safari"),
            style: .plain,
            target: self,
            action: #selector(openSafari)
        )

        let toolbar = UIToolbar()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        let back = UIBarButtonItem(image: UIImage(systemName: "chevron.left"), style: .plain, target: webView, action: #selector(WKWebView.goBack))
        let forward = UIBarButtonItem(image: UIImage(systemName: "chevron.right"), style: .plain, target: webView, action: #selector(WKWebView.goForward))
        let reload = UIBarButtonItem(image: UIImage(systemName: "arrow.clockwise"), style: .plain, target: webView, action: #selector(WKWebView.reload))
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let share = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(share))
        toolbar.items = [back, forward, reload, flex, share]
        toolbar.tintColor = accent
        toolbar.barTintColor = Theme.elevated
        toolbar.isTranslucent = false

        progress.progressTintColor = accent
        progress.trackTintColor = .clear
        progress.translatesAutoresizingMaskIntoConstraints = false

        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(progress)
        view.addSubview(webView)
        view.addSubview(toolbar)

        NSLayoutConstraint.activate([
            progress.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            progress.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progress.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progress.heightAnchor.constraint(equalToConstant: 2),
            webView.topAnchor.constraint(equalTo: progress.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor),
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        observations = [
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                guard let self else { return }
                self.progress.setProgress(Float(webView.estimatedProgress), animated: true)
                self.progress.isHidden = webView.estimatedProgress >= 1
            },
            webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
                if let title = webView.title, !title.isEmpty {
                    self?.titleLabel.text = title
                }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
                self?.navigationItem.leftBarButtonItem?.isEnabled = true
                _ = webView
            }
        ]

        var request = URLRequest(url: host)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        webView.load(request)
    }

    @objc private func close() {
        dismiss(animated: true)
    }

    @objc private func openSafari() {
        UIApplication.shared.open(webView.url ?? host)
    }

    @objc private func share() {
        guard let url = webView.url else { return }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        activity.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(activity, animated: true)
    }
}
