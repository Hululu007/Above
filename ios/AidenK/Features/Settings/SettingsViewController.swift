import UIKit

/// Accounts and app info. Every platform that the core can sign in to gets a
/// row here and shares the same generic login page.
final class SettingsViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var auth: [String: AuthState] = [:]
    private var platforms: [AppPlatform] { PlatformCatalog.shared.platforms }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "我的"
        navigationItem.largeTitleDisplayMode = .never
        navigationController?.navigationBar.prefersLargeTitles = false

        table.backgroundColor = .clear
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 78))
        header.autoresizingMask = [.flexibleWidth]
        let headerTitle = UILabel(frame: CGRect(x: 24, y: 14, width: 260, height: 38))
        headerTitle.text = "我的"
        headerTitle.font = Theme.font(ofSize: 31, weight: .heavy)
        headerTitle.textColor = Theme.textPrimary
        header.addSubview(headerTitle)
        let headerSubtitle = UILabel(frame: CGRect(x: 24, y: 50, width: 300, height: 20))
        headerSubtitle.text = "账号、外观与播放"
        headerSubtitle.font = Theme.font(ofSize: 13, weight: .medium)
        headerSubtitle.textColor = Theme.textTertiary
        header.addSubview(headerSubtitle)
        table.tableHeaderView = header

        PlatformCatalog.shared.refresh { [weak self] in
            self?.table.reloadData()
        }

        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        let isRoot = navigationController?.viewControllers.count == 1
        navigationController?.setNavigationBarHidden(isRoot, animated: animated)
        table.reloadData()
        reloadAuth()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let header = table.tableHeaderView {
            var frame = header.frame
            frame.size.width = table.bounds.width
            header.frame = frame
        }
    }

    private func reloadAuth() {
        CoreAPI.shared.authStatus { [weak self] result in
            guard let self else { return }
            if case .success(let modes) = result {
                self.auth = modes
                self.table.reloadData()
            }
        }
    }

    private func status(for mode: String) -> String {
        guard let state = auth[mode] else { return "读取中…" }
        if state.signedIn == true {
            return state.account?.isEmpty == false ? "已登录 · \(state.account!)" : "已登录"
        }
        return state.canQr == true || state.canImport == true ? "未登录" : "免登录"
    }

    private func canLogin(_ mode: String) -> Bool {
        guard let state = auth[mode] else { return false }
        return state.canQr == true || state.canImport == true
    }
}

extension SettingsViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 6 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0, 1: return 1
        case 2: return platforms.count
        case 3, 4: return 1
        default: return 3
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "外观与主题"
        case 1: return "导航栏"
        case 2: return "平台账号"
        case 3: return "插件"
        case 4: return "存储"
        default: return "关于"
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.backgroundColor = Theme.elevated
        cell.textLabel?.textColor = Theme.textPrimary
        cell.detailTextLabel?.textColor = Theme.textTertiary
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = .none

        switch indexPath.section {
        case 0:
            cell.textLabel?.text = "外观与主题"
            cell.accessoryType = .disclosureIndicator
            cell.accessoryView = accessoryLabel(AppearanceStore.shared.summary)
            cell.selectionStyle = .default
        case 1:
            cell.textLabel?.text = "自定义导航内容"
            let toggle = UISwitch()
            toggle.isOn = NavPreferences.shared.customEnabled
            toggle.onTintColor = Theme.accent
            toggle.addTarget(self, action: #selector(navToggleChanged(_:)), for: .valueChanged)
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        case 2:
            let platform = platforms[indexPath.row]
            cell.textLabel?.text = platform.title
            cell.detailTextLabel?.text = nil
            let label = UILabel()
            label.text = platform.isWeb ? "网页登录" : status(for: platform.id)
            label.font = Theme.font(ofSize: 12)
            label.textColor = Theme.textTertiary
            label.sizeToFit()
            cell.accessoryView = label
            cell.selectionStyle = .default
        case 3:
            cell.textLabel?.text = "插件管理"
            cell.accessoryType = .disclosureIndicator
            cell.accessoryView = accessoryLabel("市场 · 导入")
            cell.selectionStyle = .default
        case 4:
            cell.textLabel?.text = "清除封面缓存"
            cell.selectionStyle = .default
        default:
            if indexPath.row == 0 {
                cell.textLabel?.text = "版本"
                cell.accessoryView = accessoryLabel(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.4")
            } else if indexPath.row == 1 {
                cell.textLabel?.text = "聚合内核"
                cell.accessoryView = accessoryLabel(CoreRuntime.shared.statusText)
            } else {
                cell.textLabel?.text = "平台"
                let builtins = platforms.filter { !$0.isPlugin }.count
                let plugins = platforms.filter { $0.isPlugin }.count
                let base = "\(builtins) 个内置平台"
                cell.accessoryView = accessoryLabel(plugins > 0 ? "\(base) · \(plugins) 个插件" : base)
            }
        }
        return cell
    }

    private func accessoryLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.font(ofSize: 12)
        label.textColor = Theme.textTertiary
        label.sizeToFit()
        return label
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 0 {
            navigationController?.pushViewController(AppearanceViewController(), animated: true)
        } else if indexPath.section == 1 {
            navigationController?.pushViewController(NavigationViewController(), animated: true)
        } else if indexPath.section == 2 {
            let platform = platforms[indexPath.row]
            if platform.isWeb {
                presentWeb(platform)
            } else if canLogin(platform.id) {
                navigationController?.pushViewController(LoginViewController(mode: platform.id), animated: true)
            } else {
                showToast("\(platform.title) 免登录，直接看", in: view)
            }
        } else if indexPath.section == 3 {
            navigationController?.pushViewController(PluginListViewController(), animated: true)
        } else if indexPath.section == 4 {
            ImageLoader.shared.clear()
            showToast("封面缓存已清除", in: view)
        }
    }

    @objc private func navToggleChanged(_ sender: UISwitch) {
        NavPreferences.shared.setCustomEnabled(sender.isOn)
        table.reloadData()
    }

    private func presentWeb(_ platform: AppPlatform) {
        guard let url = platform.webURL else { return }
        let controller = WebPlatformViewController(title: platform.title, url: url, accent: platform.accent)
        let nav = UINavigationController(rootViewController: controller)
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }
}
