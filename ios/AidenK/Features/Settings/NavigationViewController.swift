import UIKit

/// 设置 → 导航栏。最多固定 5 个入口；开关关闭时使用默认的五项顺序。
final class NavigationViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var prefs: NavPreferences { .shared }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "导航栏"
        navigationItem.largeTitleDisplayMode = .never

        table.backgroundColor = .clear
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)

        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(changed), name: NavPreferences.changed, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func changed() {
        table.reloadData()
    }

    private var rows: [NavItem] { NavCatalog.all }

    private func isVisible(_ item: NavItem) -> Bool {
        prefs.visibleIDs.contains(item.id)
    }
}

extension NavigationViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 3 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return 1
        case 1: return rows.count
        default: return 1
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 1: return "显示内容"
        case 2: return "顺序"
        default: return nil
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 1:
            return "最多 5 个。关闭自定义开关时使用默认的「发现、搜索、片库、资源、我的」。"
        case 2:
            return "调整后的顺序会立即应用到顶部导航。"
        default:
            return nil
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
            cell.textLabel?.text = "自定义导航内容"
            let toggle = UISwitch()
            toggle.isOn = prefs.customEnabled
            toggle.onTintColor = Theme.accent
            toggle.addTarget(self, action: #selector(toggleCustom(_:)), for: .valueChanged)
            cell.accessoryView = toggle
        case 1:
            let item = rows[indexPath.row]
            cell.textLabel?.text = item.title
            cell.textLabel?.textColor = prefs.customEnabled ? Theme.textPrimary : Theme.textTertiary
            if isVisible(item) {
                cell.accessoryType = .checkmark
                cell.tintColor = Theme.accent
            }
            cell.selectionStyle = prefs.customEnabled ? .default : .none
        default:
            cell.textLabel?.text = "调整顺序"
            cell.detailTextLabel?.text = prefs.visibleItems.map(\.title).joined(separator: " · ")
            cell.accessoryType = .disclosureIndicator
            cell.selectionStyle = .default
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section == 1 else {
            if indexPath.section == 2 {
                navigationController?.pushViewController(NavOrderViewController(), animated: true)
            }
            return
        }
        guard prefs.customEnabled else {
            showToast("先打开自定义导航内容", in: view)
            return
        }
        let item = rows[indexPath.row]
        if !prefs.toggle(item.id), isVisible(item) == false {
            showToast("最多只能放 5 个", in: view)
        }
        table.reloadData()
    }

    @objc private func toggleCustom(_ sender: UISwitch) {
        prefs.setCustomEnabled(sender.isOn)
        table.reloadData()
    }
}

/// Drag to reorder the currently visible five (or fewer) entries.
final class NavOrderViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var items: [NavItem] { NavPreferences.shared.visibleItems }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "调整顺序"
        navigationItem.largeTitleDisplayMode = .never

        table.backgroundColor = .clear
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        table.isEditing = true
        table.allowsSelectionDuringEditing = false
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)

        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}

extension NavOrderViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 1 }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { items.count }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "按住右侧把手拖动，松手后立即生效。"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.backgroundColor = Theme.elevated
        cell.textLabel?.text = items[indexPath.row].title
        cell.textLabel?.textColor = Theme.textPrimary
        cell.selectionStyle = .none
        return cell
    }

    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        true
    }

    func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        NavPreferences.shared.move(from: sourceIndexPath.row, to: destinationIndexPath.row)
    }
}
