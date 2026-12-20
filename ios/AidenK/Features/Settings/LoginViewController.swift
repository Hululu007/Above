import UIKit

/// 抖音's login page: scan a QR (when the core can mint one) or paste the
/// Cookie exported from a browser. 红果 and 人人 don't need it.
final class LoginViewController: UIViewController {
    private let mode: String
    private let qrImage = UIImageView()
    private let qrHint = UILabel()
    private let qrButton = UIButton(type: .system)
    private let cookieField = UITextView()
    private let cookiePlaceholder = UILabel()
    private let importButton = UIButton(type: .system)
    private let stateLabel = UILabel()
    private var pollTimer: Timer?
    private var sessionId: String?
    private var polling = false

    init(mode: String) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit { pollTimer?.invalidate() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "\(Theme.name(for: mode)) 登录"
        navigationItem.largeTitleDisplayMode = .never

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 18, left: 20, bottom: 40, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor)
        ])

        stateLabel.font = .systemFont(ofSize: 13, weight: .medium)
        stateLabel.textColor = Theme.textSecondary
        stateLabel.numberOfLines = 0
        stateLabel.text = "登录后可以看抖音推荐、关注和评论。"
        stack.addArrangedSubview(stateLabel)

        // QR card
        let qrCard = UIView()
        qrCard.backgroundColor = Theme.elevated
        qrCard.layer.cornerRadius = Theme.corner
        qrCard.layer.cornerCurve = .continuous
        qrCard.translatesAutoresizingMaskIntoConstraints = false

        let qrTitle = UILabel()
        qrTitle.text = "扫码登录"
        qrTitle.font = .systemFont(ofSize: 16, weight: .bold)
        qrTitle.textColor = Theme.textPrimary
        qrTitle.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrTitle)

        qrImage.contentMode = .scaleAspectFit
        qrImage.backgroundColor = .white
        qrImage.layer.cornerRadius = 12
        qrImage.clipsToBounds = true
        qrImage.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrImage)

        qrHint.font = .systemFont(ofSize: 12)
        qrHint.textColor = Theme.textTertiary
        qrHint.numberOfLines = 0
        qrHint.textAlignment = .center
        qrHint.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrHint)

        qrButton.setTitle("刷新二维码", for: .normal)
        qrButton.setTitleColor(.white, for: .normal)
        qrButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        qrButton.backgroundColor = Theme.douyin
        qrButton.layer.cornerRadius = 18
        qrButton.translatesAutoresizingMaskIntoConstraints = false
        qrButton.addTarget(self, action: #selector(refreshQR), for: .touchUpInside)
        qrCard.addSubview(qrButton)

        NSLayoutConstraint.activate([
            qrTitle.topAnchor.constraint(equalTo: qrCard.topAnchor, constant: 16),
            qrTitle.leadingAnchor.constraint(equalTo: qrCard.leadingAnchor, constant: 16),
            qrImage.topAnchor.constraint(equalTo: qrTitle.bottomAnchor, constant: 14),
            qrImage.centerXAnchor.constraint(equalTo: qrCard.centerXAnchor),
            qrImage.widthAnchor.constraint(equalToConstant: 200),
            qrImage.heightAnchor.constraint(equalToConstant: 200),
            qrHint.topAnchor.constraint(equalTo: qrImage.bottomAnchor, constant: 10),
            qrHint.leadingAnchor.constraint(equalTo: qrCard.leadingAnchor, constant: 16),
            qrHint.trailingAnchor.constraint(equalTo: qrCard.trailingAnchor, constant: -16),
            qrButton.topAnchor.constraint(equalTo: qrHint.bottomAnchor, constant: 12),
            qrButton.centerXAnchor.constraint(equalTo: qrCard.centerXAnchor),
            qrButton.heightAnchor.constraint(equalToConstant: 36),
            qrButton.widthAnchor.constraint(equalToConstant: 140),
            qrButton.bottomAnchor.constraint(equalTo: qrCard.bottomAnchor, constant: -16)
        ])
        stack.addArrangedSubview(qrCard)

        // Cookie card
        let cookieCard = UIView()
        cookieCard.backgroundColor = Theme.elevated
        cookieCard.layer.cornerRadius = Theme.corner
        cookieCard.layer.cornerCurve = .continuous
        cookieCard.translatesAutoresizingMaskIntoConstraints = false

        let cookieTitle = UILabel()
        cookieTitle.text = "导入 Cookie"
        cookieTitle.font = .systemFont(ofSize: 16, weight: .bold)
        cookieTitle.textColor = Theme.textPrimary
        cookieTitle.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookieTitle)

        let cookieHint = UILabel()
        cookieHint.text = "电脑浏览器打开 douyin.com 并登录，从开发者工具复制 Cookie（含 sessionid），整段粘贴到这里。"
        cookieHint.font = .systemFont(ofSize: 12)
        cookieHint.textColor = Theme.textTertiary
        cookieHint.numberOfLines = 0
        cookieHint.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookieHint)

        cookieField.backgroundColor = Theme.chip
        cookieField.textColor = Theme.textPrimary
        cookieField.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        cookieField.layer.cornerRadius = 10
        cookieField.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        cookieField.autocapitalizationType = .none
        cookieField.autocorrectionType = .no
        cookieField.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookieField)

        cookiePlaceholder.text = "sessionid=…; ttwid=…; odin_tt=…"
        cookiePlaceholder.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        cookiePlaceholder.textColor = Theme.textTertiary
        cookiePlaceholder.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookiePlaceholder)

        importButton.setTitle("导入并登录", for: .normal)
        importButton.setTitleColor(.white, for: .normal)
        importButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        importButton.backgroundColor = Theme.douyin
        importButton.layer.cornerRadius = 18
        importButton.translatesAutoresizingMaskIntoConstraints = false
        importButton.addTarget(self, action: #selector(importTapped), for: .touchUpInside)
        cookieCard.addSubview(importButton)

        NSLayoutConstraint.activate([
            cookieTitle.topAnchor.constraint(equalTo: cookieCard.topAnchor, constant: 16),
            cookieTitle.leadingAnchor.constraint(equalTo: cookieCard.leadingAnchor, constant: 16),
            cookieHint.topAnchor.constraint(equalTo: cookieTitle.bottomAnchor, constant: 6),
            cookieHint.leadingAnchor.constraint(equalTo: cookieCard.leadingAnchor, constant: 16),
            cookieHint.trailingAnchor.constraint(equalTo: cookieCard.trailingAnchor, constant: -16),
            cookieField.topAnchor.constraint(equalTo: cookieHint.bottomAnchor, constant: 10),
            cookieField.leadingAnchor.constraint(equalTo: cookieCard.leadingAnchor, constant: 16),
            cookieField.trailingAnchor.constraint(equalTo: cookieCard.trailingAnchor, constant: -16),
            cookieField.heightAnchor.constraint(equalToConstant: 120),
            cookiePlaceholder.topAnchor.constraint(equalTo: cookieField.topAnchor, constant: 10),
            cookiePlaceholder.leadingAnchor.constraint(equalTo: cookieField.leadingAnchor, constant: 12),
            importButton.topAnchor.constraint(equalTo: cookieField.bottomAnchor, constant: 12),
            importButton.centerXAnchor.constraint(equalTo: cookieCard.centerXAnchor),
            importButton.heightAnchor.constraint(equalToConstant: 36),
            importButton.widthAnchor.constraint(equalToConstant: 140),
            importButton.bottomAnchor.constraint(equalTo: cookieCard.bottomAnchor, constant: -16)
        ])
        stack.addArrangedSubview(cookieCard)

        cookieField.delegate = self

        refreshState()
        startQR()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        pollTimer?.invalidate()
    }

    private func refreshState() {
        CoreAPI.shared.authStatus { [weak self] result in
            guard let self, case .success(let modes) = result, let state = modes[self.mode] else { return }
            if state.signedIn == true {
                self.stateLabel.text = "已登录" + (state.account?.isEmpty == false ? "：\(state.account!)" : "")
            }
        }
    }

    private func startQR() {
        qrHint.text = "正在获取二维码…"
        qrImage.image = nil
        CoreAPI.shared.qrStart(mode: mode) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let start):
                self.sessionId = start.sessionId
                self.qrHint.text = start.hint ?? "打开抖音 App 扫一扫"
                if let raw = start.qrUrl, let url = CoreAPI.shared.imageURL(raw: raw, source: self.mode) {
                    self.qrImage.setImage(url)
                } else {
                    self.qrImage.backgroundColor = Theme.chip
                    self.qrImage.image = UIImage(systemName: "qrcode")
                    self.qrImage.tintColor = Theme.textTertiary
                }
                self.beginPolling()
            case .failure(let error):
                self.qrHint.text = error.localizedDescription
                self.qrImage.backgroundColor = Theme.chip
                self.qrImage.image = UIImage(systemName: "qrcode")
                self.qrImage.tintColor = Theme.textTertiary
            }
        }
    }

    private func beginPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.pollOnce()
        }
    }

    private func pollOnce() {
        guard let sessionId, !polling else { return }
        polling = true
        CoreAPI.shared.qrPoll(mode: mode, sessionId: sessionId) { [weak self] result in
            guard let self else { return }
            self.polling = false
            guard case .success(let poll) = result else { return }
            switch poll.status {
            case "scanned":
                self.qrHint.text = "已扫码，请在手机上确认"
            case "confirmed":
                self.pollTimer?.invalidate()
                self.stateLabel.text = "登录成功"
                NotificationCenter.default.post(name: .aidenkAuthChanged, object: nil)
                showToast("登录成功", in: self.view)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    self.navigationController?.popViewController(animated: true)
                }
            case "expired":
                self.qrHint.text = "二维码已过期，点下面刷新"
                self.pollTimer?.invalidate()
            case "failed":
                self.qrHint.text = poll.message ?? "扫码登录失败"
                self.pollTimer?.invalidate()
            default:
                if let message = poll.message, !message.isEmpty { self.qrHint.text = message }
            }
        }
    }

    @objc private func refreshQR() {
        startQR()
    }

    @objc private func importTapped() {
        let text = cookieField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            showToast("先粘贴 Cookie", in: view)
            return
        }
        importButton.isEnabled = false
        CoreAPI.shared.importCookies(mode: mode, cookies: text) { [weak self] result in
            guard let self else { return }
            self.importButton.isEnabled = true
            switch result {
            case .success(let state):
                self.stateLabel.text = "登录成功" + (state.account?.isEmpty == false ? "：\(state.account!)" : "")
                NotificationCenter.default.post(name: .aidenkAuthChanged, object: nil)
                showToast("登录成功", in: self.view)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    self.navigationController?.popViewController(animated: true)
                }
            case .failure(let error):
                showToast(error.localizedDescription, in: self.view)
            }
        }
    }
}

extension LoginViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        cookiePlaceholder.isHidden = !textView.text.isEmpty
    }
}
