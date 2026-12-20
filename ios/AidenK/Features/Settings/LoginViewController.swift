import UIKit

/// One platform's login page. The core tells us whether a platform can mint a
/// QR code, accept a pasted Cookie, or both; the page only shows what it can
/// actually do. 抖音、B站、小红书、微信读书、喜马拉雅、TikTok、番茄、懂片帝 all
/// share this page instead of one bespoke screen per site.
final class LoginViewController: UIViewController {
    private let mode: String

    private let qrImage = UIImageView()
    private let qrHint = UILabel()
    private let qrButton = UIButton(type: .system)
    private let cookieField = UITextView()
    private let cookiePlaceholder = UILabel()
    private let importButton = UIButton(type: .system)
    private let stateLabel = UILabel()
    private let logoutButton = UIButton(type: .system)

    private let qrCard = UIView()
    private let cookieCard = UIView()

    private var pollTimer: Timer?
    private var sessionId: String?
    private var polling = false
    private var authState: AuthState?

    init(mode: String) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit { pollTimer?.invalidate() }

    private var platformName: String { Theme.name(for: mode) }
    private var accent: UIColor { Theme.accent(for: mode) }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "\(platformName) 登录"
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

        stateLabel.font = Theme.font(ofSize: 13, weight: .medium)
        stateLabel.textColor = Theme.textSecondary
        stateLabel.numberOfLines = 0
        stateLabel.text = "正在读取登录状态…"
        stack.addArrangedSubview(stateLabel)

        buildQRCard()
        stack.addArrangedSubview(qrCard)
        buildCookieCard()
        stack.addArrangedSubview(cookieCard)

        logoutButton.setTitle("退出登录", for: .normal)
        logoutButton.setTitleColor(.white, for: .normal)
        logoutButton.titleLabel?.font = Theme.font(ofSize: 14, weight: .semibold)
        logoutButton.backgroundColor = UIColor(white: 1, alpha: 0.10)
        logoutButton.layer.cornerRadius = 18
        logoutButton.layer.borderWidth = 1
        logoutButton.layer.borderColor = Theme.separator.cgColor
        logoutButton.translatesAutoresizingMaskIntoConstraints = false
        logoutButton.heightAnchor.constraint(equalToConstant: 38).isActive = true
        logoutButton.addTarget(self, action: #selector(logoutTapped), for: .touchUpInside)
        logoutButton.isHidden = true
        stack.addArrangedSubview(logoutButton)

        cookieField.delegate = self
        refreshState()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        pollTimer?.invalidate()
    }

    // MARK: - Cards

    private func buildQRCard() {
        qrCard.backgroundColor = Theme.elevated
        qrCard.layer.cornerRadius = Theme.corner
        qrCard.layer.cornerCurve = .continuous
        qrCard.translatesAutoresizingMaskIntoConstraints = false

        let qrTitle = UILabel()
        qrTitle.text = "\(platformName) 扫码登录"
        qrTitle.font = Theme.font(ofSize: 16, weight: .bold)
        qrTitle.textColor = Theme.textPrimary
        qrTitle.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrTitle)

        qrImage.contentMode = .scaleAspectFit
        qrImage.backgroundColor = .white
        qrImage.layer.cornerRadius = 12
        qrImage.clipsToBounds = true
        qrImage.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrImage)

        qrHint.font = Theme.font(ofSize: 12)
        qrHint.textColor = Theme.textTertiary
        qrHint.numberOfLines = 0
        qrHint.textAlignment = .center
        qrHint.text = "正在获取二维码…"
        qrHint.translatesAutoresizingMaskIntoConstraints = false
        qrCard.addSubview(qrHint)

        qrButton.setTitle("刷新二维码", for: .normal)
        qrButton.setTitleColor(.white, for: .normal)
        qrButton.titleLabel?.font = Theme.font(ofSize: 14, weight: .semibold)
        qrButton.backgroundColor = accent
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
    }

    private func buildCookieCard() {
        cookieCard.backgroundColor = Theme.elevated
        cookieCard.layer.cornerRadius = Theme.corner
        cookieCard.layer.cornerCurve = .continuous
        cookieCard.translatesAutoresizingMaskIntoConstraints = false

        let cookieTitle = UILabel()
        cookieTitle.text = "导入 Cookie"
        cookieTitle.font = Theme.font(ofSize: 16, weight: .bold)
        cookieTitle.textColor = Theme.textPrimary
        cookieTitle.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookieTitle)

        let cookieHint = UILabel()
        cookieHint.text = cookieHintText
        cookieHint.font = Theme.font(ofSize: 12)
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

        cookiePlaceholder.text = "粘贴整段 Cookie…"
        cookiePlaceholder.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        cookiePlaceholder.textColor = Theme.textTertiary
        cookiePlaceholder.translatesAutoresizingMaskIntoConstraints = false
        cookieCard.addSubview(cookiePlaceholder)

        importButton.setTitle("导入并登录", for: .normal)
        importButton.setTitleColor(.white, for: .normal)
        importButton.titleLabel?.font = Theme.font(ofSize: 14, weight: .semibold)
        importButton.backgroundColor = accent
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
    }

    private var cookieHintText: String {
        switch mode {
        case "douyin":
            return "电脑浏览器打开 douyin.com 并登录，从开发者工具复制 Cookie（含 sessionid），整段粘贴到这里。"
        case "bili":
            return "电脑浏览器登录 bilibili.com，复制含 SESSDATA、bili_jct、DedeUserID 的整段 Cookie。"
        case "tiktok":
            return "浏览器登录 tiktok.com，复制整段 Cookie；登录后可看关注流。"
        case "fanqie":
            return "浏览器登录 fanqienovel.com，复制整段 Cookie；登录后可同步书架和阅读进度。"
        case "ximalaya":
            return "浏览器登录 ximalaya.com，复制整段 Cookie；登录后可同步订阅和播放记录。"
        case "weread":
            return "浏览器登录 weread.qq.com，复制整段 Cookie；登录后可同步书架、笔记和阅读进度。"
        case "xhs":
            return "浏览器登录 xiaohongshu.com，复制整段 Cookie；扫码登录也可直接使用。"
        case "dongpian":
            return "浏览器登录懂片帝后，复制整段 Cookie；登录后可看会员与收藏内容。"
        default:
            return "在浏览器登录 \(platformName) 后，复制整段 Cookie 粘贴到这里。"
        }
    }

    // MARK: - State

    private func refreshState() {
        CoreAPI.shared.authStatus { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let modes):
                self.apply(modes[self.mode])
            case .failure(let error):
                self.authState = nil
                self.stateLabel.text = "读取登录状态失败：\(error.localizedDescription)"
                self.qrCard.isHidden = true
                self.cookieCard.isHidden = true
                self.logoutButton.isHidden = true
            }
        }
    }

    private func apply(_ state: AuthState?) {
        authState = state
        let canQR = state?.canQr == true
        let canImport = state?.canImport == true
        let signedIn = state?.signedIn == true

        qrCard.isHidden = !canQR
        cookieCard.isHidden = !canImport
        logoutButton.isHidden = !signedIn

        if signedIn {
            let account = state?.account?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            stateLabel.text = account.isEmpty ? "已登录" : "已登录 · \(account)"
        } else if canQR || canImport {
            stateLabel.text = "未登录 · " + (canQR && canImport ? "扫码或导入 Cookie 登录" : (canQR ? "扫码登录" : "导入 Cookie 登录"))
        } else {
            stateLabel.text = "\(platformName) 免登录，直接返回使用。"
        }

        if canQR, sessionId == nil {
            startQR()
        }
        if !canQR {
            pollTimer?.invalidate()
        }
    }

    // MARK: - QR

    private func startQR() {
        guard authState?.canQr == true else { return }
        startQRRequest()
    }

    private func startQRRequest() {
        qrHint.text = "正在获取二维码…"
        qrImage.image = nil
        CoreAPI.shared.qrStart(mode: mode) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let start):
                self.sessionId = start.sessionId
                self.qrHint.text = start.hint ?? "用 \(self.platformName) App 扫一扫"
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
        guard authState?.canQr == true else { return }
        sessionId = nil
        startQRRequest()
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

    @objc private func logoutTapped() {
        logoutButton.isEnabled = false
        CoreAPI.shared.logout(mode: mode) { [weak self] result in
            guard let self else { return }
            self.logoutButton.isEnabled = true
            switch result {
            case .success:
                self.sessionId = nil
                self.stateLabel.text = "已退出登录"
                NotificationCenter.default.post(name: .aidenkAuthChanged, object: nil)
                showToast("已退出登录", in: self.view)
                self.refreshState()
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
