import UIKit

/// Accounts and app info. Each platform row shows whether it needs a login;
/// only 抖音 has one in this build.
final class SettingsViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var auth: [String: AuthState] = [:]
    private let modes = [
        ("douyin", "抖音", "扫码或导入 Cookie 登录"),
        ("hongguo", "红果短剧", "免登录，直接刷剧"),
        ("renren", "人人影视", "免登录，直接看片")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "我的"
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true

        table.backgroundColor = Theme.background
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)
        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: view.topAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadAuth()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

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
        if let state = auth[mode], state.signedIn == true {
            return state.account?.isEmpty == false ? "已登录 · \(state.account!)" : "已登录"
        }
        return mode == "douyin" ? "未登录" : "免登录"
    }
}

extension SettingsViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 4 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return modes.count
        case 1: return 1
        case 2: return 1
        default: return 3
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "平台账号"
        case 1: return "插件"
        case 2: return "存储"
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
            let mode = modes[indexPath.row]
            cell.textLabel?.text = mode.1
            cell.detailTextLabel?.text = nil
            let label = UILabel()
            label.text = status(for: mode.0)
            label.font = .systemFont(ofSize: 12)
            label.textColor = Theme.textTertiary
            label.sizeToFit()
            cell.accessoryView = label
            cell.selectionStyle = .default
        case 1:
            cell.textLabel?.text = "插件管理"
            cell.accessoryType = .disclosureIndicator
            cell.accessoryView = accessoryLabel("市场 · 导入")
            cell.selectionStyle = .default
        case 2:
            cell.textLabel?.text = "清除封面缓存"
            cell.selectionStyle = .default
        default:
            if indexPath.row == 0 {
                cell.textLabel?.text = "版本"
                cell.accessoryView = accessoryLabel(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0")
            } else if indexPath.row == 1 {
                cell.textLabel?.text = "聚合内核"
                cell.accessoryView = accessoryLabel(CoreRuntime.shared.statusText)
            } else {
                cell.textLabel?.text = "平台"
                let plugins = PlatformCatalog.shared.platforms.filter { $0.isPlugin }.count
                let base = "3 个内置平台"
                cell.accessoryView = accessoryLabel(plugins > 0 ? "\(base) · \(plugins) 个插件" : base)
            }
        }
        return cell
    }

    private func accessoryLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 12)
        label.textColor = Theme.textTertiary
        label.sizeToFit()
        return label
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 0 {
            let mode = modes[indexPath.row]
            if mode.0 == "douyin" {
                navigationController?.pushViewController(LoginViewController(mode: mode.0), animated: true)
            } else {
                showToast("\(mode.1) 免登录，直接看", in: view)
            }
        } else if indexPath.section == 1 {
            navigationController?.pushViewController(PluginListViewController(), animated: true)
        } else if indexPath.section == 2 {
            ImageLoader.shared.clear()
            showToast("封面缓存已清除", in: view)
        }
    }
}
