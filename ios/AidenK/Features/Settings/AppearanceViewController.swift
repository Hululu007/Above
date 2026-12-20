import UIKit
import PhotosUI
import UniformTypeIdentifiers

/// 设置 → 外观与主题。Presets, a photo from the library, and two sliders that
/// dim / blur the shared background.
final class AppearanceViewController: UIViewController {
    private let table = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "外观与主题"

        table.backgroundColor = .clear
        table.separatorColor = Theme.separator
        table.dataSource = self
        table.delegate = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 72
        table.register(AppearancePreviewCell.self, forCellReuseIdentifier: AppearancePreviewCell.reuseID)
        table.register(AppearancePresetCell.self, forCellReuseIdentifier: AppearancePresetCell.reuseID)
        table.register(AppearanceSliderCell.self, forCellReuseIdentifier: AppearanceSliderCell.reuseID)
        table.register(AppearanceModeCell.self, forCellReuseIdentifier: AppearanceModeCell.reuseID)
        table.translatesAutoresizingMaskIntoConstraints = false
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
        table.reloadData()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    private func pickFontFile() {
        let types = ["ttf", "otf", "ttc", "otc"].compactMap { UTType(filenameExtension: $0) }
        guard !types.isEmpty else {
            showToast("当前系统不支持字体文件选择", in: view)
            return
        }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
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

extension AppearanceViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 7 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0, 1, 3: return 1
        case 2, 4, 5: return 2
        default: return 3
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 1: return "颜色模式"
        case 2: return "导航栏"
        case 3: return "背景"
        case 4: return "自定义图片"
        case 5: return "调整"
        case 6: return "字体"
        default: return nil
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch section {
        case 1:
            return "跟随系统会随 iOS 深色模式切换；播放器始终保持纯黑，避免影响画面。"
        case 2:
            return "「导航栏」已合并显示内容与顺序，入口会立即应用到顶部胶囊。"
        case 6:
            return "字体只改变界面文字，不改变海报与视频画面。也可以从文件导入 .ttf / .otf / .ttc。"
        default:
            return nil
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        switch indexPath.section {
        case 0: return 196
        case 3: return 116
        case 5: return 78
        default: return 58
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {
        case 0:
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearancePreviewCell.reuseID, for: indexPath) as! AppearancePreviewCell
            cell.configure()
            return cell
        case 1:
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearanceModeCell.reuseID, for: indexPath) as! AppearanceModeCell
            cell.configure(selected: AppearanceStore.shared.mode) { mode in
                AppearanceStore.shared.setMode(mode)
                tableView.reloadData()
            }
            return cell
        case 2:
            if indexPath.row == 0 {
                let cell = tableView.dequeueReusableCell(withIdentifier: "plain-nav", for: indexPath)
                cell.backgroundColor = Theme.elevated
                cell.textLabel?.text = "自定义导航内容"
                cell.textLabel?.textColor = Theme.textPrimary
                cell.accessoryView = nil
                cell.accessoryType = .none
                cell.selectionStyle = .none
                let toggle = UISwitch()
                toggle.isOn = NavPreferences.shared.customEnabled
                toggle.onTintColor = Theme.accent
                toggle.addTarget(self, action: #selector(navToggleChanged(_:)), for: .valueChanged)
                cell.accessoryView = toggle
                return cell
            }
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "plain-nav-edit")
            cell.backgroundColor = Theme.elevated
            cell.textLabel?.text = "显示内容与顺序"
            cell.detailTextLabel?.text = NavPreferences.shared.visibleItems.map(\.title).joined(separator: " · ")
            cell.textLabel?.textColor = Theme.textPrimary
            cell.detailTextLabel?.textColor = Theme.textTertiary
            cell.accessoryType = .disclosureIndicator
            cell.selectionStyle = .default
            return cell
        case 3:
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearancePresetCell.reuseID, for: indexPath) as! AppearancePresetCell
            cell.configure(selected: AppearanceStore.shared.preset) { preset in
                AppearanceStore.shared.setPreset(preset)
                tableView.reloadData()
            }
            return cell
        case 4:
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "plain")
            cell.backgroundColor = Theme.elevated
            cell.textLabel?.textColor = Theme.textPrimary
            cell.detailTextLabel?.textColor = Theme.textTertiary
            cell.accessoryType = .none
            cell.accessoryView = nil
            if indexPath.row == 0 {
                cell.textLabel?.text = "从相册选择"
                cell.detailTextLabel?.text = "JPG / PNG / HEIC"
                cell.accessoryType = .disclosureIndicator
                cell.selectionStyle = .default
            } else {
                let hasPhoto = AppearanceStore.shared.usesPhoto
                cell.textLabel?.text = "移除自定义图片"
                cell.detailTextLabel?.text = hasPhoto ? "恢复当前预设背景" : "当前使用预设背景"
                cell.textLabel?.textColor = hasPhoto ? Theme.textPrimary : Theme.textTertiary
                cell.selectionStyle = hasPhoto ? .default : .none
            }
            return cell
        case 5:
            let cell = tableView.dequeueReusableCell(withIdentifier: AppearanceSliderCell.reuseID, for: indexPath) as! AppearanceSliderCell
            if indexPath.row == 0 {
                cell.configure(title: "暗度", value: AppearanceStore.shared.dim, range: 0...0.82) { value in
                    AppearanceStore.shared.setDim(value)
                }
            } else {
                cell.configure(title: "模糊", value: AppearanceStore.shared.blur, range: 0...30) { value in
                    AppearanceStore.shared.setBlur(value)
                }
            }
            return cell
        default:
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "plain-font")
            cell.backgroundColor = Theme.elevated
            cell.textLabel?.textColor = Theme.textPrimary
            cell.detailTextLabel?.textColor = Theme.textTertiary
            cell.accessoryType = .none
            cell.accessoryView = nil
            if indexPath.row == 0 {
                cell.textLabel?.text = "选择字体"
                cell.detailTextLabel?.text = FontStore.shared.displayName
                cell.accessoryType = .disclosureIndicator
                cell.selectionStyle = .default
            } else if indexPath.row == 1 {
                cell.textLabel?.text = "从文件导入字体"
                cell.detailTextLabel?.text = "TTF / OTF / TTC"
                cell.accessoryType = .disclosureIndicator
                cell.selectionStyle = .default
            } else {
                let custom = FontStore.shared.postScriptName != nil
                cell.textLabel?.text = "恢复系统字体"
                cell.detailTextLabel?.text = custom ? "当前使用自定义字体" : "当前就是系统字体"
                cell.textLabel?.textColor = custom ? Theme.textPrimary : Theme.textTertiary
                cell.selectionStyle = custom ? .default : .none
            }
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 2 {
            if indexPath.row == 1 {
                navigationController?.pushViewController(NavigationViewController(), animated: true)
            }
        } else if indexPath.section == 4 {
            if indexPath.row == 0 {
                pickPhoto()
            } else if AppearanceStore.shared.usesPhoto {
                AppearanceStore.shared.removePhoto()
                tableView.reloadData()
            }
        } else if indexPath.section == 6 {
            if indexPath.row == 0 {
                pickFont()
            } else if indexPath.row == 1 {
                pickFontFile()
            } else if FontStore.shared.postScriptName != nil {
                FontStore.shared.reset()
                tableView.reloadData()
            }
        }
    }

    @objc private func navToggleChanged(_ sender: UISwitch) {
        NavPreferences.shared.setCustomEnabled(sender.isOn)
        table.reloadData()
    }
}

extension AppearanceViewController: UIFontPickerViewControllerDelegate {
    func pickFont() {
        let config = UIFontPickerViewController.Configuration()
        config.includeFaces = true
        config.displayUsingSystemFont = false
        let picker = UIFontPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    func fontPickerViewControllerDidCancel(_ viewController: UIFontPickerViewController) {
        viewController.dismiss(animated: true)
    }

    func fontPickerViewControllerDidPickFont(_ viewController: UIFontPickerViewController) {
        viewController.dismiss(animated: true)
        guard let descriptor = viewController.selectedFontDescriptor else { return }
        FontStore.shared.setFont(postScriptName: descriptor.postscriptName)
        table.reloadData()
    }
}

extension AppearanceViewController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        do {
            let name = try FontStore.shared.importFont(from: url)
            table.reloadData()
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
                    self.table.reloadData()
                } else {
                    showToast("读不了这张图片", in: self.view)
                }
            }
        }
    }
}

// MARK: - Cells

private final class AppearancePreviewCell: UITableViewCell {
    static let reuseID = "appearance-preview"
    private let card = UIView()
    private let background = ThemeBackgroundView()
    private let pill = UIView()
    private let navStack = UIStackView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        card.translatesAutoresizingMaskIntoConstraints = false
        card.layer.cornerRadius = 18
        card.layer.cornerCurve = .continuous
        card.clipsToBounds = true
        contentView.addSubview(card)

        background.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(background)

        let title = UILabel()
        title.text = "Above"
        title.font = Theme.font(ofSize: 26, weight: .heavy)
        title.textColor = .white
        title.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(title)

        let subtitle = UILabel()
        subtitle.text = "你的背景，所有页面通用"
        subtitle.font = Theme.font(ofSize: 11, weight: .medium)
        subtitle.textColor = UIColor(white: 1, alpha: 0.7)
        subtitle.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(subtitle)

        pill.translatesAutoresizingMaskIntoConstraints = false
        pill.backgroundColor = UIColor(hex: 0x1B1B1E).withAlphaComponent(0.94)
        pill.layer.cornerRadius = 13
        pill.layer.cornerCurve = .continuous
        card.addSubview(pill)

        navStack.axis = .horizontal
        navStack.distribution = .fillEqually
        navStack.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(navStack)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 2),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            background.topAnchor.constraint(equalTo: card.topAnchor),
            background.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            background.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            title.bottomAnchor.constraint(equalTo: subtitle.topAnchor, constant: -2),
            subtitle.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            subtitle.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            pill.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            pill.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            pill.widthAnchor.constraint(equalToConstant: 216),
            pill.heightAnchor.constraint(equalToConstant: 26),
            navStack.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 6),
            navStack.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -6),
            navStack.topAnchor.constraint(equalTo: pill.topAnchor),
            navStack.bottomAnchor.constraint(equalTo: pill.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure() {
        navStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let items = NavPreferences.shared.visibleItems
        for (index, item) in items.enumerated() {
            let label = UILabel()
            label.text = item.title
            label.font = Theme.font(ofSize: 9, weight: .semibold)
            label.textColor = index == 0 ? UIColor(hex: 0xFF3B5C) : UIColor(white: 1, alpha: 0.82)
            label.textAlignment = .center
            navStack.addArrangedSubview(label)
        }
    }
}

private final class PresetTile: UIControl {
    let preset: BackgroundPreset
    private let swatch = UIView()
    private let gradient = CAGradientLayer()
    private let name = UILabel()

    var isChosen: Bool = false {
        didSet {
            swatch.layer.borderWidth = isChosen ? 2 : 1
            swatch.layer.borderColor = (isChosen ? Theme.accent : UIColor(white: 1, alpha: 0.12)).cgColor
            name.textColor = isChosen ? Theme.textPrimary : Theme.textTertiary
        }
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
        gradient.colors = preset.colors.map(\.cgColor)
        swatch.layer.addSublayer(gradient)
        addSubview(swatch)

        name.text = preset.title
        name.font = Theme.font(ofSize: 11, weight: .medium)
        name.textColor = Theme.textTertiary
        name.textAlignment = .center
        name.translatesAutoresizingMaskIntoConstraints = false
        addSubview(name)

        NSLayoutConstraint.activate([
            swatch.topAnchor.constraint(equalTo: topAnchor),
            swatch.leadingAnchor.constraint(equalTo: leadingAnchor),
            swatch.trailingAnchor.constraint(equalTo: trailingAnchor),
            swatch.heightAnchor.constraint(equalToConstant: 54),
            name.topAnchor.constraint(equalTo: swatch.bottomAnchor, constant: 5),
            name.leadingAnchor.constraint(equalTo: leadingAnchor),
            name.trailingAnchor.constraint(equalTo: trailingAnchor),
            name.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        isChosen = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = swatch.bounds
    }
}

private final class AppearancePresetCell: UITableViewCell {
    static let reuseID = "appearance-presets"
    private let stack = UIStackView()
    private var tiles: [PresetTile] = []
    private var onSelect: ((BackgroundPreset) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        for preset in BackgroundPreset.allCases {
            let tile = PresetTile(preset: preset)
            tile.addTarget(self, action: #selector(tileTapped(_:)), for: .touchUpInside)
            tiles.append(tile)
            stack.addArrangedSubview(tile)
        }

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(selected: BackgroundPreset, onSelect: @escaping (BackgroundPreset) -> Void) {
        self.onSelect = onSelect
        for tile in tiles { tile.isChosen = tile.preset == selected }
    }

    @objc private func tileTapped(_ sender: PresetTile) {
        onSelect?(sender.preset)
    }
}

private final class AppearanceModeCell: UITableViewCell {
    static let reuseID = "appearance-mode"
    private let control = UISegmentedControl(items: AppearanceMode.allCases.map(\.title))
    private var onChange: ((AppearanceMode) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = Theme.elevated
        selectionStyle = .none
        control.selectedSegmentTintColor = Theme.accent
        control.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        control.addTarget(self, action: #selector(changed), for: .valueChanged)
        control.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(control)
        NSLayoutConstraint.activate([
            control.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            control.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            control.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(selected: AppearanceMode, onChange: @escaping (AppearanceMode) -> Void) {
        control.selectedSegmentIndex = AppearanceMode.allCases.firstIndex(of: selected) ?? 0
        self.onChange = onChange
    }

    @objc private func changed() {
        let index = control.selectedSegmentIndex
        guard AppearanceMode.allCases.indices.contains(index) else { return }
        onChange?(AppearanceMode.allCases[index])
    }
}

private final class AppearanceSliderCell: UITableViewCell {
    static let reuseID = "appearance-slider"
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()
    private let slider = UISlider()
    private var onChange: ((CGFloat) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = Theme.elevated
        selectionStyle = .none

        titleLabel.font = Theme.font(ofSize: 14, weight: .medium)
        titleLabel.textColor = Theme.textPrimary

        valueLabel.font = Theme.font(ofSize: 12, weight: .medium)
        valueLabel.textColor = Theme.textTertiary
        valueLabel.textAlignment = .right

        slider.minimumTrackTintColor = Theme.accent
        slider.maximumTrackTintColor = UIColor(white: 1, alpha: 0.14)
        slider.addTarget(self, action: #selector(changed), for: .valueChanged)

        let top = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        top.axis = .horizontal
        top.distribution = .fill
        top.alignment = .center

        let stack = UIStackView(arrangedSubviews: [top, slider])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, value: CGFloat, range: ClosedRange<CGFloat>, onChange: @escaping (CGFloat) -> Void) {
        titleLabel.text = title
        slider.minimumValue = Float(range.lowerBound)
        slider.maximumValue = Float(range.upperBound)
        slider.value = Float(value)
        valueLabel.text = String(format: "%.0f", value * (range.upperBound <= 1 ? 100 : 1)) + (range.upperBound <= 1 ? "%" : "")
        self.onChange = onChange
    }

    @objc private func changed() {
        let value = CGFloat(slider.value)
        valueLabel.text = String(format: "%.0f", value * (slider.maximumValue <= 1 ? 100 : 1)) + (slider.maximumValue <= 1 ? "%" : "")
        onChange?(value)
    }
}
