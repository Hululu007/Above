import UIKit

/// Import a plugin subscription index. This build stores the index URL and
/// keeps it beside installed plugins; package installation still uses the
/// existing .zip / .mdp / market paths.
final class SubscriptionViewController: UIViewController {
    private let field = UITextField()
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private let store = SubscriptionStore.shared

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "插件订阅"
        navigationItem.largeTitleDisplayMode = .never

        if navigationController?.presentingViewController != nil {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                title: "完成",
                style: .done,
                target: self,
                action: #selector(close)
            )
        }

        buildInput()
        buildTable()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    private func buildInput() {
        let card = UIView()
        card.backgroundColor = Theme.elevated
        card.layer.cornerRadius = 14
        card.layer.cornerCurve = .continuous
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = Theme.chip
        field.textColor = Theme.textPrimary
        field.tintColor = Theme.appAccent
        field.font = Theme.font(ofSize: 13)
        field.keyboardType = .URL
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.returnKeyType = .done
        field.delegate = self
        field.layer.cornerRadius = 10
        field.layer.cornerCurve = .continuous
        field.attributedPlaceholder = NSAttributedString(
            string: "https://example.com/plugins.json",
            attributes: [.foregroundColor: Theme.textTertiary]
        )
        let padding = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        field.leftView = padding
        field.leftViewMode = .always
        card.addSubview(field)

        let add = UIButton(type: .system)
        add.setTitle("添加", for: .normal)
        add.titleLabel?.font = Theme.font(ofSize: 14, weight: .semibold)
        add.setTitleColor(.white, for: .normal)
        add.backgroundColor = Theme.appAccent
        add.layer.cornerRadius = 10
        add.layer.cornerCurve = .continuous
        add.translatesAutoresizingMaskIntoConstraints = false
        add.addTarget(self, action: #selector(addTapped), for: .touchUpInside)
        card.addSubview(add)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            card.heightAnchor.constraint(equalToConstant: 62),
            field.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            field.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            field.heightAnchor.constraint(equalToConstant: 38),
            field.trailingAnchor.constraint(equalTo: add.leadingAnchor, constant: -8),
            add.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            add.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            add.widthAnchor.constraint(equalToConstant: 58),
            add.heightAnchor.constraint(equalToConstant: 34)
        ])
    }

    private func buildTable() {
        table.backgroundColor = .clear
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 58
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)

        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 86),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func close() {
        dismiss(animated: true)
    }

    @objc private func addTapped() {
        if let error = store.add(field.text ?? "") {
            showToast(error, in: view)
            return
        }
        field.text = ""
        field.resignFirstResponder()
        table.reloadData()
        showToast("订阅已添加", in: view)
    }
}

extension SubscriptionViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        addTapped()
        return true
    }
}

extension SubscriptionViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        max(1, store.items.count)
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "已添加"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "订阅只保存索引地址；插件安装仍走 .zip / .mdp / 插件市场。"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "subscription")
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
        cell.selectionStyle = .none

        if store.items.isEmpty {
            cell.textLabel?.text = "还没有订阅源"
            cell.detailTextLabel?.text = "在上面的输入框粘贴订阅链接"
            cell.textLabel?.textColor = Theme.textTertiary
            return cell
        }

        let item = store.items[indexPath.row]
        let host = URL(string: item.url)?.host ?? item.url
        cell.textLabel?.text = host
        cell.detailTextLabel?.text = item.url
        return cell
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !store.items.isEmpty else { return nil }
        let action = UIContextualAction(style: .destructive, title: "删除") { [weak self] _, _, done in
            self?.store.remove(at: indexPath.row)
            self?.table.reloadData()
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [action])
    }
}
