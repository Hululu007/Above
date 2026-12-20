import UIKit

/// The floating pill at the top of every page. It owns the six primary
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
    private var selectedIndex = 0

    init(titles: [String]) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = UIColor(hex: 0x1B1B1E).withAlphaComponent(0.96)
        layer.cornerRadius = 26
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = UIColor(white: 1, alpha: 0.08).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.42
        layer.shadowRadius = 22
        layer.shadowOffset = CGSize(width: 0, height: 10)

        menuButton.translatesAutoresizingMaskIntoConstraints = false
        menuButton.tintColor = UIColor(white: 1, alpha: 0.9)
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

        for (index, title) in titles.enumerated() {
            let button = UIButton(type: .system)
            button.tag = index
            button.setTitle(title, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
            button.setTitleColor(UIColor(white: 1, alpha: 0.9), for: .normal)
            button.layer.cornerRadius = 18
            button.layer.cornerCurve = .continuous
            button.heightAnchor.constraint(equalToConstant: 36).isActive = true
            button.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            buttons.append(button)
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

        setSelected(0, animated: false)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSelected(_ index: Int, animated: Bool) {
        guard buttons.indices.contains(index) else { return }
        selectedIndex = index
        let changes = {
            for (i, button) in self.buttons.enumerated() {
                let active = i == index
                button.backgroundColor = active ? UIColor(hex: 0x3A0D12) : .clear
                button.setTitleColor(
                    active ? UIColor(hex: 0xFF3B5C) : UIColor(white: 1, alpha: 0.9),
                    for: .normal
                )
            }
        }
        if animated {
            UIView.animate(withDuration: 0.18, animations: changes)
        } else {
            changes()
        }
    }

    @objc private func tapped(_ sender: UIButton) {
        setSelected(sender.tag, animated: true)
        onSelect?(sender.tag)
    }
}
