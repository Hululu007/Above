import UIKit
import PhotosUI
import UniformTypeIdentifiers

/// 设置 → 外观与主题。按 i 短剧的设置页思路重做：整页滚动、分组卡片、
/// 轻量分隔线，不再用系统 insetGrouped 表格，避免切换背景时被系统背景
/// 盖住，也让深/浅色和自定义字体有统一的呈现。
final class AppearanceViewController: UIViewController {
    private let scroll = UIScrollView()
    private let content = UIStackView()
    private let preview = AppearancePreviewCard()
    private let modeControl = UISegmentedControl(items: AppearanceMode.allCases.map(\.title))
    private let accentWell = UIColorWell()
    private let accentResetRow = AppearanceRow(title: "恢复默认强调色")
    private let navSwitch = UISwitch()
    private let navSummary = UILabel()
    private let visualThemeRow = UIStackView()
    private var visualThemeCards: [AppearanceThemeCard] = []
    private let presetRow = UIStackView()
    private let customImageSubtitle = UILabel()
    private let fontName = UILabel()
    private let fontResetRow = AppearanceRow(title: "恢复系统字体")
    private lazy var dimRow = AppearanceSliderRow(title: "暗度", range: 0...0.82)
    private lazy var blurRow = AppearanceSliderRow(title: "模糊", range: 0...30)
    private var observers: [NSObjectProtocol] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "外观与主题"
        navigationItem.largeTitleDisplayMode = .never

        scroll.alwaysBounceVertical = true
        scroll.showsVerticalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        content.axis = .vertical
        content.spacing = 22
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 14),
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -28),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32)
        ])

        buildPreview()
        buildVisualTheme()
        buildMode()
        buildAccent()
        buildNavigation()
        buildBackground()
        buildCustomImage()
        buildAdjust()
        buildFont()
        refreshAll()

        observers.append(NotificationCenter.default.addObserver(
            forName: AppearanceStore.changed, object: nil, queue: .main
        ) { [weak self] _ in self?.refreshAll() })
        observers.append(NotificationCenter.default.addObserver(
            forName: NavPreferences.changed, object: nil, queue: .main
        ) { [weak self] _ in self?.refreshNavigation() })
        observers.append(NotificationCenter.default.addObserver(
            forName: FontStore.changed, object: nil, queue: .main
        ) { [weak self] _ in self?.refreshFont() })
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshAll()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    // MARK: - Sections

    private func buildPreview() {
        content.addArrangedSubview(preview)
        preview.heightAnchor.constraint(equalToConstant: 188).isActive = true
    }

    private func buildVisualTheme() {
        visualThemeRow.axis = .horizontal
        visualThemeRow.distribution = .fillEqually
        visualThemeRow.spacing = 10

        visualThemeCards = AppVisualTheme.allCases.map { theme in
            let card = AppearanceThemeCard(theme: theme)
            card.addTarget(self, action: #selector(visualThemeTapped(_:)), for: .touchUpInside)
            visualThemeRow.addArrangedSubview(card)
            return card
        }

        let card = AppearanceCard()
        card.addArrangedSubview(visualThemeRow, inset: UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        content.addArrangedSubview(section("外观与背景", card, footer: "曜石手绘是磨砂手账质感；液态玻璃使用半透明材质和更轻的底栏。背景与颜色模式仍可单独设置。"))
    }

    private func buildMode() {
        modeControl.selectedSegmentTintColor = Theme.appAccent
        modeControl.setTitleTextAttributes([
            .foregroundColor: UIColor.white,
            .font: Theme.font(ofSize: 12, weight: .semibold)
        ], for: .selected)
        modeControl.setTitleTextAttributes([
            .foregroundColor: Theme.textSecondary,
            .font: Theme.font(ofSize: 12, weight: .medium)
        ], for: .normal)
        modeControl.addTarget(self, action: #selector(modeChanged), for: .valueChanged)
        modeControl.heightAnchor.constraint(equalToConstant: 36).isActive = true

        let card = AppearanceCard()
        card.addArrangedSubview(modeControl)
        content.addArrangedSubview(section("颜色模式", card, footer: "跟随系统会随 iOS 深色模式切换；播放器始终保持纯黑。"))
    }

    private func buildAccent() {
        accentWell.supportsAlpha = false
        accentWell.selectedColor = AppearanceStore.shared.customAccent ?? Theme.appAccent
        accentWell.addTarget(self, action: #selector(accentChanged), for: .valueChanged)
        accentWell.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            accentWell.widthAnchor.constraint(equalToConstant: 34),
            accentWell.heightAnchor.constraint(equalToConstant: 34)
        ])

        let pickRow = AppearanceRow(title: "自定义强调色")
        pickRow.addAccessory(accentWell)
        accentResetRow.onTap = { [weak self] in
            AppearanceStore.shared.setAccent(nil)
            self?.refreshAll()
        }

        let card = AppearanceCard()
        card.addArrangedSubview(pickRow)
        card.addSeparator()
        card.addArrangedSubview(accentResetRow)
        content.addArrangedSubview(section("强调色", card, footer: "强调色会应用到按钮、选中态、滑块与导航高亮；不改变各平台自身的品牌色。"))
    }

    private func buildNavigation() {
        navSwitch.onTintColor = Theme.appAccent
        navSwitch.addTarget(self, action: #selector(navToggleChanged(_:)), for: .valueChanged)

        let switchRow = AppearanceRow(title: "自定义导航内容")
        switchRow.addAccessory(navSwitch)
        switchRow.onTap = { [weak self] in self?.presentNavigation() }

        navSummary.font = Theme.font(ofSize: 12)
        navSummary.textColor = Theme.textTertiary
        navSummary.textAlignment = .right
        navSummary.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let editRow = AppearanceRow(title: "显示内容与顺序", subtitle: "拖动排序 · 可自由增减")
        editRow.addAccessory(navSummary)
        editRow.onTap = { [weak self] in self?.presentNavigation() }

        let card = AppearanceCard()
        card.addArrangedSubview(switchRow)
        card.addSeparator()
        card.addArrangedSubview(editRow)
        content.addArrangedSubview(section("导航栏", card, footer: "已合并显示内容与顺序；不再限制可显示的数量，修改会立即应用到顶部胶囊。"))
    }

    private func buildBackground() {
        presetRow.axis = .horizontal
        presetRow.distribution = .fillEqually
        presetRow.spacing = 8
        for preset in BackgroundPreset.allCases {
            let tile = AppearancePresetTile(preset: preset)
            tile.addTarget(self, action: #selector(presetTapped(_:)), for: .touchUpInside)
            presetRow.addArrangedSubview(tile)
        }
        let card = AppearanceCard()
        card.addArrangedSubview(presetRow, inset: UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14))
        content.addArrangedSubview(section("背景", card, footer: "背景会应用到六个主页面；浅色模式只保留轻遮罩，不盖住图片。"))
    }

    private func buildCustomImage() {
        let choose = AppearanceRow(title: "从相册选择", subtitle: "JPG / PNG / HEIC")
        choose.onTap = { [weak self] in self?.pickPhoto() }

        customImageSubtitle.font = Theme.font(ofSize: 12)
        customImageSubtitle.textColor = Theme.textTertiary
        customImageSubtitle.textAlignment = .right
        let remove = AppearanceRow(title: "移除自定义图片")
        remove.addAccessory(customImageSubtitle)
        remove.onTap = { [weak self] in
            guard AppearanceStore.shared.usesPhoto else { return }
            AppearanceStore.shared.removePhoto()
            self?.refreshAll()
        }

        let card = AppearanceCard()
        card.addArrangedSubview(choose)
        card.addSeparator()
        card.addArrangedSubview(remove)
        content.addArrangedSubview(section("自定义图片", card))
    }

    private func buildAdjust() {
        dimRow.onChange = { value in AppearanceStore.shared.setDim(value) }
        blurRow.onChange = { value in AppearanceStore.shared.setBlur(value) }
        let card = AppearanceCard()
        card.addArrangedSubview(dimRow)
        card.addSeparator()
        card.addArrangedSubview(blurRow)
        content.addArrangedSubview(section("调整", card))
    }

    private func buildFont() {
        let pick = AppearanceRow(title: "选择字体")
        fontName.font = Theme.font(ofSize: 12)
        fontName.textColor = Theme.textTertiary
        fontName.textAlignment = .right
        pick.addAccessory(fontName)
        pick.onTap = { [weak self] in self?.pickFont() }

        let importRow = AppearanceRow(title: "从文件导入字体", subtitle: "TTF / OTF / TTC")
        importRow.onTap = { [weak self] in self?.pickFontFile() }

        fontResetRow.onTap = { [weak self] in
            guard FontStore.shared.postScriptName != nil else { return }
            FontStore.shared.reset()
            self?.refreshFont()
        }

        let card = AppearanceCard()
        card.addArrangedSubview(pick)
        card.addSeparator()
        card.addArrangedSubview(importRow)
        card.addSeparator()
        card.addArrangedSubview(fontResetRow)
        content.addArrangedSubview(section("字体", card, footer: "字体只改变界面文字，不改变海报与视频画面。"))
    }

    // MARK: - Layout helpers

    private func section(_ title: String, _ card: UIView, footer: String? = nil) -> UIStackView {
        let wrap = UIStackView()
        wrap.axis = .vertical
        wrap.spacing = 9

        let header = UILabel()
        header.text = title
        header.textAlignment = .left
        header.font = Theme.font(ofSize: 12, weight: .semibold)
        header.textColor = Theme.textTertiary
        wrap.addArrangedSubview(header)

        wrap.addArrangedSubview(card)

        if let footer {
            let note = UILabel()
            note.text = footer
            note.font = Theme.font(ofSize: 11)
            note.textColor = Theme.textTertiary
            note.numberOfLines = 0
            wrap.addArrangedSubview(note)
        }
        return wrap
    }

    // MARK: - Actions

    @objc private func modeChanged() {
        let index = modeControl.selectedSegmentIndex
        guard AppearanceMode.allCases.indices.contains(index) else { return }
        AppearanceStore.shared.setMode(AppearanceMode.allCases[index])
        refreshAll()
    }

    @objc private func navToggleChanged(_ sender: UISwitch) {
        NavPreferences.shared.setCustomEnabled(sender.isOn)
        refreshNavigation()
    }

    @objc private func presetTapped(_ sender: AppearancePresetTile) {
        AppearanceStore.shared.setPreset(sender.preset)
        refreshAll()
    }

    @objc private func visualThemeTapped(_ sender: AppearanceThemeCard) {
        AppearanceStore.shared.setVisualTheme(sender.theme)
        refreshAll()
    }

    @objc private func accentChanged() {
        guard let color = accentWell.selectedColor else { return }
        AppearanceStore.shared.setAccent(color)
        refreshAll()
    }

    private func presentNavigation() {
        navigationController?.pushViewController(NavigationViewController(), animated: true)
    }

    private func refreshAll() {
        modeControl.selectedSegmentIndex = AppearanceMode.allCases.firstIndex(of: AppearanceStore.shared.mode) ?? 0
        modeControl.selectedSegmentTintColor = Theme.appAccent
        navSwitch.onTintColor = Theme.appAccent
        navSwitch.isOn = NavPreferences.shared.customEnabled
        refreshNavigation()
        refreshVisualTheme()
        refreshAccent()
        refreshBackgroundTiles()
        refreshCardStyles()
        dimRow.value = AppearanceStore.shared.dim
        blurRow.value = AppearanceStore.shared.blur
        customImageSubtitle.text = AppearanceStore.shared.usesPhoto ? "当前使用自定义图片" : "当前使用预设背景"
        refreshFont()
        preview.refresh()
    }

    private func refreshNavigation() {
        navSwitch.isOn = NavPreferences.shared.customEnabled
        navSummary.text = NavPreferences.shared.visibleItems.map(\.title).joined(separator: " · ")
        preview.refreshNavigation()
    }

    private func refreshBackgroundTiles() {
        for case let tile as AppearancePresetTile in presetRow.arrangedSubviews {
            tile.isChosen = tile.preset == AppearanceStore.shared.preset
        }
    }

    private func refreshVisualTheme() {
        for card in visualThemeCards {
            card.isChosen = card.theme == AppearanceStore.shared.visualTheme
        }
    }

    private func refreshAccent() {
        accentWell.selectedColor = AppearanceStore.shared.customAccent ?? Theme.appAccent
        accentResetRow.isEnabled = AppearanceStore.shared.customAccent != nil
        accentResetRow.alpha = AppearanceStore.shared.customAccent != nil ? 1 : 0.45
    }

    private func refreshCardStyles() {
        for case let section as UIStackView in content.arrangedSubviews {
            for case let card as AppearanceCard in section.arrangedSubviews {
                card.refreshStyle()
            }
        }
    }

    private func refreshFont() {
        let custom = FontStore.shared.postScriptName != nil
        fontName.text = FontStore.shared.displayName
        fontResetRow.isEnabled = custom
        fontResetRow.alpha = custom ? 1 : 0.45
    }

    // MARK: - Pickers

    private func pickFont() {
        let config = UIFontPickerViewController.Configuration()
        config.includeFaces = true
        config.displayUsingSystemFont = false
        let picker = UIFontPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func pickFontFile() {
        let types = ["ttf", "otf", "ttc", "otc"].compactMap { UTType(filenameExtension: $0) }
        let allowed = types.isEmpty ? [UTType.data] : types
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowed, asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    private func pickPhoto() {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }
}

// MARK: - UIFontPicker / Document / Photo

extension AppearanceViewController: UIFontPickerViewControllerDelegate {
    func fontPickerViewControllerDidCancel(_ viewController: UIFontPickerViewController) {
        viewController.dismiss(animated: true)
    }

    func fontPickerViewControllerDidPickFont(_ viewController: UIFontPickerViewController) {
        viewController.dismiss(animated: true)
        guard let descriptor = viewController.selectedFontDescriptor else { return }
        if FontStore.shared.setFont(descriptor: descriptor) {
            refreshFont()
            showToast("已切换字体：\(FontStore.shared.displayName)", in: view)
        } else {
            showToast("这个字体没有可用的字形，换一个试试", in: view)
        }
    }
}

extension AppearanceViewController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        controller.dismiss(animated: true)
        guard let url = urls.first else { return }
        do {
            let name = try FontStore.shared.importFont(from: url)
            refreshFont()
            showToast("已导入字体：\(name)", in: view)
        } catch {
            showToast(error.localizedDescription, in: view)
        }
    }
}

extension AppearanceViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if let image = object as? UIImage {
                    AppearanceStore.shared.setPhoto(image)
                    self.refreshAll()
                } else {
                    showToast("读不了这张图片", in: self.view)
                }
            }
        }
    }
}

// MARK: - Small views

private final class AppearanceCard: UIView {
    private let stack = UIStackView()

    init() {
        super.init(frame: .zero)
        backgroundColor = Theme.elevated
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        layer.borderColor = Theme.separator.cgColor
        clipsToBounds = true

        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func addArrangedSubview(_ view: UIView, inset: UIEdgeInsets = .zero) {
        if inset.top == 0 && inset.left == 0 && inset.bottom == 0 && inset.right == 0 {
            stack.addArrangedSubview(view)
        } else {
            let wrap = UIView()
            wrap.addSubview(view)
            view.pinToEdges(of: wrap, insets: inset)
            stack.addArrangedSubview(wrap)
        }
    }

    func addSeparator() {
        let wrap = UIView()
        let line = UIView()
        line.backgroundColor = Theme.separator
        line.translatesAutoresizingMaskIntoConstraints = false
        wrap.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -16),
            line.topAnchor.constraint(equalTo: wrap.topAnchor),
            line.bottomAnchor.constraint(equalTo: wrap.bottomAnchor),
            wrap.heightAnchor.constraint(equalToConstant: 0.5)
        ])
        stack.addArrangedSubview(wrap)
    }

    func refreshStyle() {
        backgroundColor = Theme.elevated
        layer.borderColor = Theme.separator.resolvedColor(with: traitCollection).cgColor
        setNeedsDisplay()
    }
}

private class AppearanceRow: UIControl {
    let titleLabel = UILabel()
    let subtitleLabel = UILabel()
    private let textStack = UIStackView()
    private let accessoryWrap = UIView()
    private var accessory: UIView?
    var onTap: (() -> Void)?

    init(title: String, subtitle: String? = nil) {
        super.init(frame: .zero)
        titleLabel.text = title
        titleLabel.textAlignment = .left
        titleLabel.font = Theme.font(ofSize: 15, weight: .medium)
        titleLabel.textColor = Theme.textPrimary
        subtitleLabel.text = subtitle
        subtitleLabel.textAlignment = .left
        subtitleLabel.font = Theme.font(ofSize: 11)
        subtitleLabel.textColor = Theme.textTertiary
        subtitleLabel.isHidden = subtitle == nil

        textStack.axis = .vertical
        textStack.spacing = 3
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)
        textStack.translatesAutoresizingMaskIntoConstraints = false

        accessoryWrap.translatesAutoresizingMaskIntoConstraints = false
        accessoryWrap.setContentHuggingPriority(.required, for: .horizontal)

        addSubview(textStack)
        addSubview(accessoryWrap)
        NSLayoutConstraint.activate([
            textStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            textStack.topAnchor.constraint(equalTo: topAnchor, constant: 13),
            textStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -13),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: accessoryWrap.leadingAnchor, constant: -12),
            accessoryWrap.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            accessoryWrap.centerYAnchor.constraint(equalTo: centerYAnchor),
            accessoryWrap.leadingAnchor.constraint(greaterThanOrEqualTo: textStack.trailingAnchor, constant: 12),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 50)
        ])
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func addAccessory(_ view: UIView) {
        accessory?.removeFromSuperview()
        accessory = view
        view.translatesAutoresizingMaskIntoConstraints = false
        accessoryWrap.addSubview(view)
        view.pinToEdges(of: accessoryWrap)
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.72 : 1 }
    }

    @objc private func tapped() {
        onTap?()
    }
}

private final class AppearanceSliderRow: UIView {
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let slider = UISlider()
    private let range: ClosedRange<CGFloat>
    var onChange: ((CGFloat) -> Void)?

    var value: CGFloat = 0 {
        didSet {
            slider.value = Float(value)
            updateLabel()
        }
    }

    init(title: String, range: ClosedRange<CGFloat>) {
        self.range = range
        super.init(frame: .zero)
        titleLabel.text = title
        titleLabel.font = Theme.font(ofSize: 14, weight: .medium)
        titleLabel.textColor = Theme.textPrimary

        valueLabel.font = Theme.font(ofSize: 12, weight: .medium)
        valueLabel.textColor = Theme.textTertiary
        valueLabel.textAlignment = .right

        slider.minimumValue = Float(range.lowerBound)
        slider.maximumValue = Float(range.upperBound)
        slider.minimumTrackTintColor = Theme.appAccent
        slider.maximumTrackTintColor = Theme.separator
        slider.addTarget(self, action: #selector(changed), for: .valueChanged)

        let head = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        head.axis = .horizontal
        head.distribution = .fill
        head.alignment = .center

        let stack = UIStackView(arrangedSubviews: [head, slider])
        stack.axis = .vertical
        stack.spacing = 7
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        stack.pinToEdges(of: self, insets: UIEdgeInsets(top: 12, left: 16, bottom: 10, right: 16))
        updateLabel()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func changed() {
        value = CGFloat(slider.value)
        onChange?(value)
    }

    private func updateLabel() {
        if range.upperBound <= 1 {
            valueLabel.text = String(format: "%.0f%%", value * 100)
        } else {
            valueLabel.text = String(format: "%.0f", value)
        }
    }
}

private final class AppearanceThemeCard: UIControl {
    let theme: AppVisualTheme
    private let preview = UIView()
    private let gradient = CAGradientLayer()
    private let icon = UIImageView()
    private let name = UILabel()
    private let detail = UILabel()

    var isChosen = false {
        didSet { updateStyle() }
    }

    init(theme: AppVisualTheme) {
        self.theme = theme
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 16
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        clipsToBounds = true

        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.layer.cornerRadius = 10
        preview.layer.cornerCurve = .continuous
        preview.clipsToBounds = true
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        preview.layer.addSublayer(gradient)
        addSubview(preview)

        let minibar = UIView()
        minibar.backgroundColor = UIColor(white: 1, alpha: theme.isGlass ? 0.18 : 0.10)
        minibar.layer.cornerRadius = 5
        minibar.translatesAutoresizingMaskIntoConstraints = false
        preview.addSubview(minibar)

        let sparkle = UIImageView(image: UIImage(systemName: "sparkle"))
        sparkle.tintColor = theme.isGlass
            ? UIColor(hex: 0xB6F36B)
            : UIColor(white: 1, alpha: 0.90)
        sparkle.translatesAutoresizingMaskIntoConstraints = false
        preview.addSubview(sparkle)

        name.text = theme.title
        name.font = Theme.font(ofSize: 13, weight: .semibold)
        name.textColor = Theme.textPrimary
        name.translatesAutoresizingMaskIntoConstraints = false
        addSubview(name)

        detail.text = theme.subtitle
        detail.font = Theme.font(ofSize: 10)
        detail.textColor = Theme.textTertiary
        detail.numberOfLines = 2
        detail.translatesAutoresizingMaskIntoConstraints = false
        addSubview(detail)

        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        addSubview(icon)

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: 126),
            preview.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            preview.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            preview.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            preview.heightAnchor.constraint(equalToConstant: 48),
            minibar.centerXAnchor.constraint(equalTo: preview.centerXAnchor),
            minibar.centerYAnchor.constraint(equalTo: preview.centerYAnchor),
            minibar.widthAnchor.constraint(equalToConstant: 46),
            minibar.heightAnchor.constraint(equalToConstant: 10),
            sparkle.centerXAnchor.constraint(equalTo: minibar.trailingAnchor, constant: 14),
            sparkle.centerYAnchor.constraint(equalTo: preview.centerYAnchor),
            sparkle.widthAnchor.constraint(equalToConstant: 12),
            sparkle.heightAnchor.constraint(equalToConstant: 12),
            name.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 11),
            name.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 9),
            name.trailingAnchor.constraint(lessThanOrEqualTo: icon.leadingAnchor, constant: -4),
            detail.leadingAnchor.constraint(equalTo: name.leadingAnchor),
            detail.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 2),
            detail.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            icon.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            icon.centerYAnchor.constraint(equalTo: name.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 18),
            icon.heightAnchor.constraint(equalToConstant: 18)
        ])
        gradient.colors = theme.previewColors.map(\.cgColor)
        updateStyle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = preview.bounds
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateStyle()
    }

    private func updateStyle() {
        backgroundColor = isChosen
            ? Theme.appAccent.withAlphaComponent(0.14)
            : Theme.elevated
        layer.borderWidth = isChosen ? 2 : 1
        layer.borderColor = (isChosen ? Theme.appAccent : Theme.separator)
            .resolvedColor(with: traitCollection).cgColor
        let symbol = isChosen ? "checkmark.circle.fill" : "circle"
        icon.image = UIImage(systemName: symbol)
        icon.tintColor = isChosen ? Theme.appAccent : Theme.textTertiary
    }
}

private final class AppearancePresetTile: UIControl {
    let preset: BackgroundPreset
    private let swatch = UIView()
    private let gradient = CAGradientLayer()
    private let name = UILabel()

    var isChosen = false {
        didSet { updateStyle() }
    }

    init(preset: BackgroundPreset) {
        self.preset = preset
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        swatch.translatesAutoresizingMaskIntoConstraints = false
        swatch.layer.cornerRadius = 12
        swatch.layer.cornerCurve = .continuous
        swatch.clipsToBounds = true
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        swatch.layer.addSublayer(gradient)
        addSubview(swatch)

        name.text = preset.title(for: traitCollection.userInterfaceStyle)
        name.font = Theme.font(ofSize: 10, weight: .medium)
        name.textColor = Theme.textTertiary
        name.textAlignment = .center
        name.translatesAutoresizingMaskIntoConstraints = false
        addSubview(name)

        NSLayoutConstraint.activate([
            swatch.topAnchor.constraint(equalTo: topAnchor),
            swatch.leadingAnchor.constraint(equalTo: leadingAnchor),
            swatch.trailingAnchor.constraint(equalTo: trailingAnchor),
            swatch.heightAnchor.constraint(equalToConstant: 52),
            name.topAnchor.constraint(equalTo: swatch.bottomAnchor, constant: 5),
            name.leadingAnchor.constraint(equalTo: leadingAnchor),
            name.trailingAnchor.constraint(equalTo: trailingAnchor),
            name.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        updateStyle()
        updateGradient()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = swatch.bounds
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateGradient()
        updateStyle()
        name.text = preset.title(for: traitCollection.userInterfaceStyle)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        name.text = preset.title(for: traitCollection.userInterfaceStyle)
        updateGradient()
    }

    private func updateStyle() {
        swatch.layer.borderWidth = isChosen ? 2 : 1
        swatch.layer.borderColor = (isChosen ? Theme.appAccent : Theme.separator)
            .resolvedColor(with: traitCollection).cgColor
        name.textColor = isChosen ? Theme.textPrimary : Theme.textTertiary
    }

    private func updateGradient() {
        let light = traitCollection.userInterfaceStyle == .light
        gradient.colors = (light ? preset.lightColors : preset.colors).map(\.cgColor)
    }
}

private final class AppearancePreviewCard: UIView {
    private let background = ThemeBackgroundView()
    private let navStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous
        clipsToBounds = true

        background.translatesAutoresizingMaskIntoConstraints = false
        addSubview(background)

        let mark = UILabel()
        mark.text = "Above"
        mark.font = Theme.font(ofSize: 29, weight: .heavy)
        mark.textColor = Theme.textPrimary
        mark.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mark)

        let caption = UILabel()
        caption.text = "你的背景，所有页面通用"
        caption.font = Theme.font(ofSize: 11, weight: .medium)
        caption.textColor = Theme.textSecondary
        caption.translatesAutoresizingMaskIntoConstraints = false
        addSubview(caption)

        let pill = UIView()
        pill.backgroundColor = UIColor(hex: 0x1B1B1E).withAlphaComponent(0.92)
        pill.layer.cornerRadius = 13
        pill.layer.cornerCurve = .continuous
        pill.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pill)

        navStack.axis = .horizontal
        navStack.distribution = .fillEqually
        navStack.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(navStack)

        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: topAnchor),
            background.leadingAnchor.constraint(equalTo: leadingAnchor),
            background.trailingAnchor.constraint(equalTo: trailingAnchor),
            background.bottomAnchor.constraint(equalTo: bottomAnchor),
            mark.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18),
            mark.bottomAnchor.constraint(equalTo: caption.topAnchor, constant: -3),
            caption.leadingAnchor.constraint(equalTo: mark.leadingAnchor),
            caption.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
            pill.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            pill.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            pill.widthAnchor.constraint(equalToConstant: 218),
            pill.heightAnchor.constraint(equalToConstant: 27),
            navStack.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 6),
            navStack.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -6),
            navStack.topAnchor.constraint(equalTo: pill.topAnchor),
            navStack.bottomAnchor.constraint(equalTo: pill.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func refresh() {
        background.refresh()
    }

    func refreshNavigation() {
        navStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, item) in NavPreferences.shared.visibleItems.enumerated() {
            let label = UILabel()
            label.text = item.title
            label.font = Theme.font(ofSize: 9, weight: .semibold)
            label.textColor = index == 0 ? Theme.appAccent : UIColor(white: 1, alpha: 0.84)
            label.textAlignment = .center
            navStack.addArrangedSubview(label)
        }
    }
}
