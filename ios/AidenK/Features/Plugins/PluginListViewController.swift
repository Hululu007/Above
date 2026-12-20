import UIKit
import UniformTypeIdentifiers

/// Plugin shelf: install from the core's market, import a bundle from a link
/// or the Files app, and remove what is no longer wanted. Installed plugins
/// become new platforms on 首页 and in 搜索 via `PlatformCatalog`.
final class PluginListViewController: UIViewController {

    private enum Row {
        case importLink
        case importFile
        case importIDJ
        case subscribe
        case installed(PluginInfo)
        case market(MarketPlugin)
        case placeholder(String)
    }

    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var installed: [PluginInfo] = []
    private var market: [MarketPlugin] = []
    private var marketError: String?
    private var loadingInstalled = false
    private var loadingMarket = false
    private var busy: Set<String> = []
    private lazy var refresh = UIRefreshControl()

    private var rows: [[Row]] {
        var sections: [[Row]] = []
        sections.append([.importLink, .importFile, .importIDJ, .subscribe])

        if loadingInstalled && installed.isEmpty {
            sections.append([.placeholder("正在读取已安装插件…")])
        } else if installed.isEmpty {
            sections.append([.placeholder("还没有安装插件。装一个后它会出现在首页的平台栏里。")])
        } else {
            sections.append(installed.map { Row.installed($0) })
        }

        if loadingMarket && market.isEmpty {
            sections.append([.placeholder("正在连接插件市场…")])
        } else if market.isEmpty {
            sections.append([.placeholder(marketError ?? "插件市场暂时没有内容")])
        } else {
            sections.append(market.map { Row.market($0) })
        }
        return sections
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "资源"
        navigationItem.largeTitleDisplayMode = .never

        table.backgroundColor = .clear
        table.isOpaque = false
        table.backgroundView = nil
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 64
        table.translatesAutoresizingMaskIntoConstraints = false
        table.refreshControl = refresh
        refresh.tintColor = Theme.textSecondary
        refresh.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 78))
        header.autoresizingMask = [.flexibleWidth]
        let headerTitle = UILabel(frame: CGRect(x: 24, y: 14, width: 260, height: 38))
        headerTitle.text = "资源"
        headerTitle.font = Theme.font(ofSize: 31, weight: .heavy)
        headerTitle.textColor = Theme.textPrimary
        header.addSubview(headerTitle)
        let headerSubtitle = UILabel(frame: CGRect(x: 24, y: 50, width: 320, height: 20))
        headerSubtitle.text = "插件、订阅与内容来源"
        headerSubtitle.font = Theme.font(ofSize: 13, weight: .medium)
        headerSubtitle.textColor = Theme.textTertiary
        header.addSubview(headerSubtitle)
        table.tableHeaderView = header

        view.addSubview(table)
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
        loadAll()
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

    @objc private func pullToRefresh() {
        loadAll()
    }

    // MARK: - Loading

    private func loadAll() {
        loadPlugins()
        loadMarket()
    }

    private func loadPlugins() {
        loadingInstalled = true
        table.reloadData()
        CoreAPI.shared.installedPlugins { [weak self] result in
            guard let self else { return }
            self.loadingInstalled = false
            switch result {
            case .success(let plugins):
                self.installed = plugins.sorted { lhs, rhs in
                    let leftBuiltin = lhs.builtin ?? false
                    let rightBuiltin = rhs.builtin ?? false
                    if leftBuiltin != rightBuiltin { return !leftBuiltin }
                    return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
                }
            case .failure(let error):
                self.installed = []
                showToast(error.localizedDescription, in: self.view)
            }
            self.refresh.endRefreshing()
            self.table.reloadData()
        }
    }

    private func loadMarket() {
        loadingMarket = true
        marketError = nil
        table.reloadData()
        CoreAPI.shared.pluginMarket { [weak self] result in
            guard let self else { return }
            self.loadingMarket = false
            switch result {
            case .success(let plugins):
                self.market = plugins
            case .failure(let error):
                self.market = []
                self.marketError = "插件市场连不上：\(error.localizedDescription)"
            }
            self.refresh.endRefreshing()
            self.table.reloadData()
        }
    }

    // MARK: - Actions

    private func promptForLink() {
        let alert = UIAlertController(title: "从链接安装",
                                      message: "填 .zip / .mdp 插件包或 bundle JSON 的直链。",
                                      preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "https://example.com/plugin.zip"
            field.keyboardType = .URL
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "安装", style: .default) { [weak self, weak alert] _ in
            guard let self else { return }
            let text = alert?.textFields?.first?.text ?? ""
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else {
                showToast("链接要 http(s) 开头", in: self.view)
                return
            }
            self.importFrom(url: url)
        })
        present(alert, animated: true)
    }

    private func pickFile() {
        // `.item` keeps vendor extensions like `.mdp` selectable; contents are
        // validated after picking.
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    private func importFrom(url: URL) {
        showToast("正在下载插件…", in: view)
        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.setValue("Above/2.0 (iOS)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    showToast("下载失败：\(error.localizedDescription)", in: self.view)
                    return
                }
                if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                    showToast("下载失败（HTTP \(http.statusCode)）", in: self.view)
                    return
                }
                guard let data, !data.isEmpty else {
                    showToast("下载回来是空的", in: self.view)
                    return
                }
                self.install(data)
            }
        }.resume()
    }

    private func presentSubscription() {
        let controller = SubscriptionViewController()
        let nav = UINavigationController(rootViewController: controller)
        nav.modalPresentationStyle = .formSheet
        present(nav, animated: true)
    }

    private func install(_ data: Data) {
        do {
            let bundle = try PluginBundleBuilder.bundleData(from: data)
            showToast("正在安装插件…", in: view)
            CoreAPI.shared.installPlugin(bundleData: bundle) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let plugin):
                    showToast("已安装 \(plugin?.title ?? "插件")", in: self.view)
                    PlatformCatalog.shared.refresh()
                    self.loadPlugins()
                    self.loadMarket()
                case .failure(let error):
                    showToast(error.localizedDescription, in: self.view)
                }
            }
        } catch {
            showToast(error.localizedDescription, in: view)
        }
    }

    private func installMarket(_ plugin: MarketPlugin) {
        guard !busy.contains(plugin.id) else { return }
        busy.insert(plugin.id)
        table.reloadData()
        CoreAPI.shared.installMarketPlugin(id: plugin.id) { [weak self] result in
            guard let self else { return }
            self.busy.remove(plugin.id)
            switch result {
            case .success(let info):
                showToast("已安装 \(info?.title ?? plugin.title)", in: self.view)
                PlatformCatalog.shared.refresh()
                self.loadPlugins()
                self.loadMarket()
            case .failure(let error):
                self.table.reloadData()
                showToast(error.localizedDescription, in: self.view)
            }
        }
    }

    private func remove(_ plugin: PluginInfo) {
        let alert = UIAlertController(title: "卸载 \(plugin.title)？",
                                      message: "插件会从首页和搜索里消失，已下载的进度不受影响。",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "卸载", style: .destructive) { [weak self] _ in
            guard let self else { return }
            CoreAPI.shared.removePlugin(id: plugin.id) { result in
                switch result {
                case .success:
                    showToast("已卸载 \(plugin.title)", in: self.view)
                    PlatformCatalog.shared.refresh()
                    self.loadPlugins()
                    self.loadMarket()
                case .failure(let error):
                    showToast(error.localizedDescription, in: self.view)
                }
            }
        })
        present(alert, animated: true)
    }
}

// MARK: - Table

extension PluginListViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int { rows.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows[safe: section]?.count ?? 0
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "导入"
        case 1: return "已安装"
        case 2: return "插件市场"
        default: return nil
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard section == 2 else { return nil }
        return "插件由第三方提供，会把内容接进首页与搜索；认不认识来源就别装。"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "plugin")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "plugin")
        cell.backgroundColor = Theme.elevated
        cell.isOpaque = false
        cell.contentView.isOpaque = false
        cell.contentView.backgroundColor = .clear
        cell.textLabel?.font = Theme.font(ofSize: 15, weight: .medium)
        cell.textLabel?.textAlignment = .left
        cell.textLabel?.textColor = Theme.textPrimary
        cell.detailTextLabel?.font = Theme.font(ofSize: 12)
        cell.detailTextLabel?.textAlignment = .left
        cell.detailTextLabel?.textColor = Theme.textTertiary
        cell.detailTextLabel?.numberOfLines = 2
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = .default

        guard let row = rows[safe: indexPath.section]?[safe: indexPath.row] else { return cell }

        switch row {
        case .importLink:
            cell.textLabel?.text = "从链接安装"
            cell.detailTextLabel?.text = "插件包直链（.zip / .mdp / .idjplugin / JSON）"
            cell.accessoryType = .disclosureIndicator
        case .importFile:
            cell.textLabel?.text = "从文件导入"
            cell.detailTextLabel?.text = "在「文件」里选 .zip / .mdp / .idjplugin"
            cell.accessoryType = .disclosureIndicator
        case .importIDJ:
            cell.textLabel?.text = "导入 i短剧插件"
            cell.detailTextLabel?.text = "选 .idjplugin，会自动转换成 Above 插件"
            cell.accessoryType = .disclosureIndicator
        case .subscribe:
            cell.textLabel?.text = "导入插件订阅"
            cell.detailTextLabel?.text = "保存订阅源，插件索引从这里更新"
            cell.accessoryType = .disclosureIndicator
        case .installed(let plugin):
            cell.textLabel?.text = plugin.title
            let version = plugin.version.map { "v\($0)" } ?? "v?"
            let kind = (plugin.builtin ?? false) ? "内置" : "插件"
            cell.detailTextLabel?.text = "\(version) · \(kind) · \(plugin.id)"
            cell.selectionStyle = (plugin.builtin ?? false) ? .none : .default
            cell.accessoryType = (plugin.builtin ?? false) ? .none : .disclosureIndicator
        case .market(let plugin):
            cell.textLabel?.text = plugin.title
            var pieces: [String] = []
            if let description = plugin.description, !description.isEmpty { pieces.append(description) }
            if let author = plugin.author, !author.isEmpty { pieces.append("by \(author)") }
            cell.detailTextLabel?.text = pieces.joined(separator: " · ")
            cell.selectionStyle = plugin.isInstalled ? .none : .default
            cell.accessoryView = marketAccessory(plugin)
        case .placeholder(let text):
            cell.textLabel?.text = nil
            cell.detailTextLabel?.text = text
            cell.selectionStyle = .none
        }
        return cell
    }

    private func marketAccessory(_ plugin: MarketPlugin) -> UIView {
        let label = UILabel()
        if busy.contains(plugin.id) {
            label.text = "安装中…"
        } else if plugin.hasUpdate {
            label.text = "更新"
        } else if plugin.isInstalled {
            label.text = "已安装"
        } else {
            label.text = "安装"
        }
        label.font = Theme.font(ofSize: 13, weight: .semibold)
        label.textColor = plugin.isInstalled ? Theme.textTertiary : Theme.appAccent
        label.sizeToFit()
        return label
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let row = rows[safe: indexPath.section]?[safe: indexPath.row] else { return }
        switch row {
        case .importLink:
            promptForLink()
        case .importFile, .importIDJ:
            pickFile()
        case .subscribe:
            presentSubscription()
        case .installed(let plugin):
            if !(plugin.builtin ?? false) { remove(plugin) }
        case .market(let plugin):
            if !plugin.isInstalled || plugin.hasUpdate { installMarket(plugin) }
        case .placeholder:
            break
        }
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let row = rows[safe: indexPath.section]?[safe: indexPath.row],
              case .installed(let plugin) = row, !(plugin.builtin ?? false) else { return nil }
        let action = UIContextualAction(style: .destructive, title: "卸载") { [weak self] _, _, done in
            self?.remove(plugin)
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [action])
    }
}

// MARK: - Files

extension PluginListViewController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            install(data)
        } catch {
            showToast("读不了这个文件：\(error.localizedDescription)", in: view)
        }
    }
}
