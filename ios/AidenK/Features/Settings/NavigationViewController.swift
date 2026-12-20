import UIKit

/// 外观与主题 → 导航栏。显示内容和顺序放在同一张表里：上面的一行是开关，
/// 中间是当前导航（可按住右侧把手拖动排序），下面是还没加入的入口。
final class NavigationViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var prefs: NavPreferences { .shared }

    private var visible: [NavItem] { prefs.visibleItems }
    private var hidden: [NavItem] {
        let shown = Set(prefs.visibleIDs)
        return NavCatalog.all.filter { !shown.contains($0.id) }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "导航栏"
        navigationItem.largeTitleDisplayMode = .never

        table.backgroundColor = .clear
        table.isOpaque = false
        table.backgroundView = nil
        table.isOpaque = false
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        table.translatesAutoresizingMaskIntoConstraints = false
        table.isEditing = true
        table.allowsSelectionDuringEditing = true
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
}

extension NavigationViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 4 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0, 3: return 1
        case 1: return visible.count
        default: return hidden.count
        }
    }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        if let header = view as? UITableViewHeaderFooterView {
            header.textLabel?.textAlignment = .left
            header.textLabel?.font = Theme.font(ofSize: 12, weight: .semibold)
            header.textLabel?.textColor = Theme.textTertiary
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 1: return "显示内容与顺序"
        case 2: return hidden.isEmpty ? nil : "更多内容"
        default: return nil
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 0:
            return "关闭后固定使用默认的「发现、搜索、片库、资源、我的」。"
        case 1:
            return "可自由增减；按住右侧把手拖动即可调整顺序，点按可移出导航栏。"
        case 2:
            return hidden.isEmpty ? nil : "点按即可加入导航栏，不再限制数量。"
        default:
            return nil
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.backgroundColor = Theme.elevated
        cell.contentView.backgroundColor = .clear
        cell.textLabel?.font = Theme.font(ofSize: 15, weight: .medium)
        cell.textLabel?.textColor = Theme.textPrimary
        cell.textLabel?.textAlignment = .left
        cell.indentationLevel = 0
        cell.indentationWidth = 0
        cell.detailTextLabel?.font = Theme.font(ofSize: 12)
        cell.detailTextLabel?.textColor = Theme.textTertiary
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = .none
        cell.showsReorderControl = false

        switch indexPath.section {
        case 0:
            cell.textLabel?.text = "自定义导航内容"
            let toggle = UISwitch()
            toggle.isOn = prefs.customEnabled
            toggle.onTintColor = Theme.appAccent
            toggle.addTarget(self, action: #selector(toggleCustom(_:)), for: .valueChanged)
            cell.accessoryView = toggle
        case 1:
            let item = visible[indexPath.row]
            cell.textLabel?.text = item.title
            cell.textLabel?.textColor = prefs.customEnabled ? Theme.textPrimary : Theme.textTertiary
            cell.showsReorderControl = prefs.customEnabled
            cell.selectionStyle = prefs.customEnabled ? .default : .none
        case 2:
            let item = hidden[indexPath.row]
            cell.textLabel?.text = item.title
            cell.textLabel?.textColor = prefs.customEnabled ? Theme.textPrimary : Theme.textTertiary
            let add = UILabel()
            add.text = prefs.customEnabled ? "加入" : "已关闭"
            add.font = Theme.font(ofSize: 12, weight: .medium)
            add.textColor = prefs.customEnabled ? Theme.appAccent : Theme.textTertiary
            add.sizeToFit()
            cell.accessoryView = add
            cell.selectionStyle = prefs.customEnabled ? .default : .none
        default:
            cell.textLabel?.text = "恢复默认"
            cell.textLabel?.textColor = Theme.appAccent
            cell.selectionStyle = .default
        }
        return cell
    }

    func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        indexPath.section == 1 && prefs.customEnabled
    }

    func tableView(_ tableView: UITableView, targetIndexPathForMoveFromRowAt sourceIndexPath: IndexPath,
                   toProposedIndexPath proposedDestinationIndexPath: IndexPath) -> IndexPath {
        guard sourceIndexPath.section == 1, proposedDestinationIndexPath.section == 1 else {
            return sourceIndexPath
        }
        return proposedDestinationIndexPath
    }

    func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        guard sourceIndexPath.section == 1, destinationIndexPath.section == 1 else { return }
        prefs.move(from: sourceIndexPath.row, to: destinationIndexPath.row)
        table.reloadData()
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch indexPath.section {
        case 1:
            guard prefs.customEnabled else { return }
            guard visible.count > 1 else {
                showToast("至少保留一个导航项", in: view)
                return
            }
            prefs.toggle(visible[indexPath.row].id)
            table.reloadData()
        case 2:
            guard prefs.customEnabled else {
                showToast("先打开自定义导航内容", in: view)
                return
            }
            let item = hidden[indexPath.row]
            if !prefs.toggle(item.id) {
                showToast("至少保留一个导航项", in: view)
            }
            table.reloadData()
        case 3:
            prefs.reset()
            table.reloadData()
        default:
            break
        }
    }

    @objc private func toggleCustom(_ sender: UISwitch) {
        prefs.setCustomEnabled(sender.isOn)
        table.reloadData()
    }
}
