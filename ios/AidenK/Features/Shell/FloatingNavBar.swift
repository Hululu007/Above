import UIKit

/// The floating pill at the top of every page. It owns up to five primary
/// destinations and the leading resource menu.
final class FloatingNavBar: UIView {
    var onSelect: ((Int) -> Void)?
    var menu: UIMenu? {
        didSet {
            menuButton.menu = menu
            menuButton.showsMenuAsPrimaryAction = menu != nil
        }
    }

    private let menuButton = UIButton(type: .system)
    private let stack = UIStackView()
    private var buttons: [UIButton] = []
    private var pageIndexes: [Int] = []

    init(items: [NavItem]) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = Theme.navBackground
        layer.cornerRadius = 26
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = Theme.navBorder.resolvedColor(with: traitCollection).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.34
        layer.shadowRadius = 22
        layer.shadowOffset = CGSize(width: 0, height: 10)

        menuButton.translatesAutoresizingMaskIntoConstraints = false
        menuButton.tintColor = Theme.textPrimary.withAlphaComponent(0.9)
        let symbol = UIImage(systemName: "sidebar.left") ?? UIImage(systemName: "line.3.horizontal")
        menuButton.setImage(symbol, for: .normal)
        menuButton.setPreferredSymbolConfiguration(
            UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold),
            forImageIn: .normal
        )
        menuButton.accessibilityLabel = "资源与插件"
        addSubview(menuButton)

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fillEqually
        stack.spacing = 0
        addSubview(stack)

        for item in items {
            let button = UIButton(type: .system)
            button.tag = item.pageIndex
            button.setTitle(item.title, for: .normal)
            button.titleLabel?.font = Theme.font(ofSize: 12.5, weight: .semibold)
            button.setTitleColor(Theme.navText, for: .normal)
            button.layer.cornerRadius = 18
            button.layer.cornerCurve = .continuous
            button.heightAnchor.constraint(equalToConstant: 36).isActive = true
            button.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            buttons.append(button)
            pageIndexes.append(item.pageIndex)
            stack.addArrangedSubview(button)
        }

        NSLayoutConstraint.activate([
            menuButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            menuButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            menuButton.widthAnchor.constraint(equalToConstant: 40),
            menuButton.heightAnchor.constraint(equalToConstant: 40),
            stack.leadingAnchor.constraint(equalTo: menuButton.trailingAnchor, constant: 2),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])

        setSelected(pageIndexes.first ?? 0, animated: false)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        backgroundColor = Theme.navBackground
        layer.borderColor = Theme.navBorder.resolvedColor(with: traitCollection).cgColor
        applySelection(animated: false)
    }

    func setSelected(_ pageIndex: Int, animated: Bool) {
        guard pageIndexes.contains(pageIndex) else {
            for button in buttons {
                button.backgroundColor = .clear
                button.setTitleColor(Theme.navText, for: .normal)
            }
            return
        }
        applySelection(animated: animated, selectedPage: pageIndex)
    }

    /// Called when 曜石手绘 / 液态玻璃 changes. Colors are dynamic, but the
    /// layer-backed pill and its selection fill need an explicit refresh.
    func refreshStyle() {
        backgroundColor = Theme.navBackground
        layer.borderColor = Theme.navBorder.resolvedColor(with: traitCollection).cgColor
        menuButton.tintColor = Theme.textPrimary.withAlphaComponent(0.9)
        for button in buttons {
            button.setTitleColor(Theme.navText, for: .normal)
        }
        applySelection(animated: false)
    }

    private func applySelection(animated: Bool, selectedPage: Int? = nil) {
        let target = selectedPage ?? currentSelectedPage
        let changes = {
            for (i, button) in self.buttons.enumerated() {
                let active = self.pageIndexes[safe: i] == target
                button.backgroundColor = active ? Theme.navSelectedBackground : .clear
                button.setTitleColor(active ? Theme.navSelectedText : Theme.navText, for: .normal)
            }
        }
        if animated {
            UIView.animate(withDuration: 0.18, animations: changes)
        } else {
            changes()
        }
    }

    private var currentSelectedPage: Int {
        for (i, button) in buttons.enumerated() where button.backgroundColor != .clear {
            return pageIndexes[safe: i] ?? 0
        }
        return pageIndexes.first ?? 0
    }

    @objc private func tapped(_ sender: UIButton) {
        setSelected(sender.tag, animated: true)
        onSelect?(sender.tag)
    }
}
