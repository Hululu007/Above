import UIKit

/// MyDouyin 的 iPad 侧边栏：上面是 Above 自己的入口，下面是内置平台分组。
/// 入口仍然完全来自 `NavPreferences`，所以自定义导航不会在 iPad 上失效。
final class SidebarView: UIView {

    static let width: CGFloat = 250

    var onSelectPage: ((Int) -> Void)?
    var onSelectPlatform: ((String) -> Void)?
    var onShowAllPlatforms: (() -> Void)?
    var onCollapse: (() -> Void)?

    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private var navButtons: [Int: UIButton] = [:]
    private var selectedPage = 0
    private weak var popoverSource: UIView?

    private struct PlatformGroup {
        let title: String
        let symbol: String
        let ids: [String]
    }

    private let groups: [PlatformGroup] = [
        PlatformGroup(title: "短视频", symbol: "play.rectangle.fill",
                      ids: ["douyin", "tiktok"]),
        PlatformGroup(title: "红果短剧", symbol: "flame.fill",
                      ids: ["hongguo"]),
        PlatformGroup(title: "视频社区", symbol: "rectangle.stack.fill",
                      ids: ["bili", "youtube", "xhs", "kuaishou"]),
        PlatformGroup(title: "影视剧集", symbol: "film.fill",
                      ids: ["renren", "tvbox", "dongpian", "kanju", "weibo", "douban"]),
        PlatformGroup(title: "聚合直播", symbol: "dot.radiowaves.left.and.right",
                      ids: ["live"]),
        PlatformGroup(title: "阅读听书", symbol: "books.vertical.fill",
                      ids: ["fanqie", "ximalaya", "weread"])
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        build()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        build()
    }

    func setSelected(page: Int) {
        selectedPage = page
        for (index, button) in navButtons {
            style(button, selected: index == page)
        }
    }

    func refresh() {
        backgroundColor = Theme.background
        layer.borderColor = Theme.separator.cgColor
        rebuild()
    }

    private func build() {
        backgroundColor = Theme.background
        layer.borderWidth = 0.5
        layer.borderColor = Theme.separator.cgColor

        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.showsVerticalScrollIndicator = false
        scroll.alwaysBounceVertical = true
        addSubview(scroll)

        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),

            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -28)
        ])
        rebuild()
    }

    private func rebuild() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        navButtons.removeAll()

        stack.addArrangedSubview(makeBrand())
        stack.setCustomSpacing(18, after: stack.arrangedSubviews.last!)
        for item in NavPreferences.shared.visibleItems {
            let button = makeNavButton(item)
            navButtons[item.pageIndex] = button
            stack.addArrangedSubview(button)
        }
        style(navButtons[selectedPage], selected: true)

        stack.addArrangedSubview(makeGap(22))
        stack.addArrangedSubview(makeSectionTitle("内置平台", trailing: "⌘1–6"))
        for (index, group) in groups.enumerated() {
            stack.addArrangedSubview(makeGroupButton(group, index: index))
        }
        stack.addArrangedSubview(makeGap(10))
        let all = makeAllPlatformsButton()
        stack.addArrangedSubview(all)
        popoverSource = all
    }

    private func makeBrand() -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10

        let icon = UIView()
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.backgroundColor = Theme.elevated
        icon.layer.cornerRadius = 10
        icon.layer.cornerCurve = .continuous
        icon.layer.borderWidth = 0.5
        icon.layer.borderColor = Theme.separator.cgColor
        icon.widthAnchor.constraint(equalToConstant: 38).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 38).isActive = true

        let glyph = UIImageView(image: UIImage(systemName: "play.rectangle.fill"))
        glyph.tintColor = Theme.appAccent
        glyph.contentMode = .scaleAspectFit
        glyph.translatesAutoresizingMaskIntoConstraints = false
        icon.addSubview(glyph)
        NSLayoutConstraint.activate([
            glyph.centerXAnchor.constraint(equalTo: icon.centerXAnchor),
            glyph.centerYAnchor.constraint(equalTo: icon.centerYAnchor),
            glyph.widthAnchor.constraint(equalToConstant: 21),
            glyph.heightAnchor.constraint(equalToConstant: 21)
        ])

        let labels = UIStackView()
        labels.axis = .vertical
        labels.spacing = 1
        let title = UILabel()
        title.text = "Above"
        title.font = Theme.exactFont(ofSize: 20, weight: .semibold)
        title.textColor = Theme.textPrimary
        let subtitle = UILabel()
        subtitle.text = "MyDouyin 同款 · 聚合版"
        subtitle.font = Theme.exactFont(ofSize: 11, weight: .regular)
        subtitle.textColor = Theme.textTertiary
        labels.addArrangedSubview(title)
        labels.addArrangedSubview(subtitle)

        row.addArrangedSubview(icon)
        row.addArrangedSubview(labels)
        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spacer)
        let collapse = UIButton(type: .system)
        collapse.setImage(UIImage(systemName: "sidebar.left"), for: .normal)
        collapse.tintColor = Theme.textSecondary
        collapse.backgroundColor = Theme.elevated
        collapse.layer.cornerRadius = 8
        collapse.translatesAutoresizingMaskIntoConstraints = false
        collapse.widthAnchor.constraint(equalToConstant: 30).isActive = true
        collapse.heightAnchor.constraint(equalToConstant: 30).isActive = true
        collapse.addTarget(self, action: #selector(tappedCollapse), for: .touchUpInside)
        row.addArrangedSubview(collapse)
        return row
    }

    private func makeNavButton(_ item: NavItem) -> UIButton {
        let button = UIButton(type: .system)
        button.tag = item.pageIndex
        button.contentHorizontalAlignment = .leading
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        button.heightAnchor.constraint(equalToConstant: 42).isActive = true
        button.layer.cornerRadius = 11
        button.layer.cornerCurve = .continuous
        button.setImage(UIImage(systemName: symbol(for: item.id)), for: .normal)
        button.setTitle("  " + item.title, for: .normal)
        button.titleLabel?.font = Theme.exactFont(ofSize: 15, weight: .medium)
        button.tintColor = Theme.textSecondary
        button.addTarget(self, action: #selector(tappedPage(_:)), for: .touchUpInside)
        style(button, selected: item.pageIndex == selectedPage)
        return button
    }

    private func makeSectionTitle(_ title: String, trailing: String? = nil) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        let label = UILabel()
        label.text = title
        label.font = Theme.exactFont(ofSize: 11, weight: .medium)
        label.textColor = Theme.textTertiary
        row.addArrangedSubview(label)
        row.addArrangedSubview(UIView())
        if let trailing {
            let right = UILabel()
            right.text = trailing
            right.font = Theme.exactFont(ofSize: 10, weight: .regular)
            right.textColor = Theme.textTertiary
            row.addArrangedSubview(right)
        }
        row.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return row
    }

    private func makeGroupButton(_ group: PlatformGroup, index: Int) -> UIButton {
        let available = group.ids.filter { id in
            PlatformCatalog.shared.platforms.contains(where: { $0.id == id })
        }
        let names = available.compactMap { PlatformCatalog.shared.platform(for: $0)?.title }
        let button = UIButton(type: .system)
        button.contentHorizontalAlignment = .leading
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        button.layer.cornerRadius = 10
        button.layer.cornerCurve = .continuous

        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: group.symbol)
        config.imagePadding = 10
        config.baseForegroundColor = Theme.textPrimary
        config.title = group.title
        config.subtitle = names.prefix(3).joined(separator: " / ")
        config.titleAlignment = .leading
        config.contentInsets = .zero
        button.configuration = config
        button.configurationUpdateHandler = { button in
            var updated = button.configuration
            updated?.baseForegroundColor = Theme.textPrimary
            updated?.subtitleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var out = incoming
                out.foregroundColor = Theme.textTertiary
                out.font = Theme.exactFont(ofSize: 10, weight: .regular)
                return out
            }
            button.configuration = updated
        }
        button.titleLabel?.font = Theme.exactFont(ofSize: 14, weight: .medium)
        button.tintColor = Theme.appAccent

        var actions: [UIAction] = []
        for id in available {
            guard let platform = PlatformCatalog.shared.platform(for: id) else { continue }
            actions.append(UIAction(title: platform.title, image: UIImage(systemName: "play.rectangle")) { [weak self] _ in
                self?.onSelectPlatform?(id)
            })
        }
        if actions.isEmpty { return button }
        button.menu = UIMenu(title: group.title, children: actions)
        button.showsMenuAsPrimaryAction = true
        button.accessibilityLabel = group.title
        return button
    }

    private func makeAllPlatformsButton() -> UIButton {
        let button = UIButton(type: .system)
        button.contentHorizontalAlignment = .leading
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        button.heightAnchor.constraint(equalToConstant: 42).isActive = true
        button.layer.cornerRadius = 10
        button.backgroundColor = Theme.elevated
        button.setImage(UIImage(systemName: "square.grid.2x2"), for: .normal)
        button.setTitle("  展开平台面板", for: .normal)
        button.titleLabel?.font = Theme.exactFont(ofSize: 13, weight: .medium)
        button.tintColor = Theme.textSecondary
        button.setTitleColor(Theme.textPrimary, for: .normal)
        button.addTarget(self, action: #selector(tappedAllPlatforms), for: .touchUpInside)
        return button
    }

    private func makeGap(_ height: CGFloat) -> UIView {
        let gap = UIView()
        gap.heightAnchor.constraint(equalToConstant: height).isActive = true
        return gap
    }

    private func style(_ button: UIButton?, selected: Bool) {
        guard let button else { return }
        button.backgroundColor = selected ? Theme.appAccent.withAlphaComponent(0.15) : .clear
        button.setTitleColor(selected ? Theme.appAccent : Theme.textPrimary, for: .normal)
        button.tintColor = selected ? Theme.appAccent : Theme.textSecondary
    }

    private func symbol(for id: String) -> String {
        switch id {
        case "discover": return "play.rectangle.on.rectangle"
        case "search": return "magnifyingglass"
        case "library": return "square.stack"
        case "resources": return "puzzlepiece.extension"
        case "music": return "music.note"
        default: return "person.crop.circle"
        }
    }

    @objc private func tappedPage(_ sender: UIButton) {
        onSelectPage?(sender.tag)
    }

    @objc private func tappedAllPlatforms() {
        onShowAllPlatforms?()
    }

    @objc private func tappedCollapse() {
        onCollapse?()
    }

    var anchorView: UIView { popoverSource ?? self }
}
