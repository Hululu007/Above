import UIKit

/// Cross-platform search: one query, one section per site, each keeping the
/// site's own results.
final class SearchViewController: UIViewController {
    private let searchBar = UISearchBar()
    private var sections: [SearchSection] = []
    private var collectionView: UICollectionView!
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let hintLabel = UILabel()
    private let hotStack = UIStackView()
    private let hintContainer = UIView()
    private var searchWork: DispatchWorkItem?
    private var lastQuery = ""

    private let hotWords = ["庆余年", "短剧", "狂飙", "综艺", "电影", "纪录片"]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        title = "搜索"
        navigationItem.largeTitleDisplayMode = .never

        buildSearchBar()
        buildCollection()
        buildHint()

        spinner.color = Theme.textSecondary
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 72)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }

    private func buildSearchBar() {
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.delegate = self
        searchBar.placeholder = "搜索各平台内容"
        searchBar.searchBarStyle = .minimal
        searchBar.backgroundImage = UIImage()
        searchBar.tintColor = Theme.appAccent
        searchBar.searchTextField.backgroundColor = Theme.chip
        searchBar.searchTextField.textColor = Theme.textPrimary
        searchBar.searchTextField.font = Theme.font(ofSize: 15)
        searchBar.searchTextField.attributedPlaceholder = NSAttributedString(
            string: "搜索各平台内容",
            attributes: [
                .foregroundColor: Theme.textTertiary,
                .font: Theme.font(ofSize: 15)
            ]
        )
        searchBar.searchTextField.layer.cornerRadius = 12
        searchBar.searchTextField.layer.cornerCurve = .continuous
        searchBar.searchTextField.clipsToBounds = true
        view.addSubview(searchBar)
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            searchBar.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    private func buildCollection() {
        let layout = UICollectionViewCompositionalLayout { [weak self] index, environment in
            guard let self, let section = self.sections[safe: index] else { return nil }
            if (section.items ?? []).isEmpty {
                let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
                let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(96)), subitems: [item])
                let layout = NSCollectionLayoutSection(group: group)
                layout.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 18, trailing: 16)
                layout.boundarySupplementaryItems = [
                    NSCollectionLayoutBoundarySupplementaryItem(
                        layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(42)),
                        elementKind: UICollectionView.elementKindSectionHeader,
                        alignment: .top
                    )
                ]
                return layout
            }
            let columns: CGFloat = environment.container.effectiveContentSize.width > 700 ? 5 : 3
            let spacing: CGFloat = 10
            let width = (environment.container.effectiveContentSize.width - 32 - spacing * (columns - 1)) / columns
            let height = width * 1.5 + 60
            let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(height)), subitem: item, count: Int(columns))
            group.interItemSpacing = .fixed(spacing)
            let layout = NSCollectionLayoutSection(group: group)
            layout.interGroupSpacing = 16
            layout.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 18, trailing: 16)
            layout.boundarySupplementaryItems = [
                NSCollectionLayoutBoundarySupplementaryItem(
                    layoutSize: NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(42)),
                    elementKind: UICollectionView.elementKindSectionHeader,
                    alignment: .top
                )
            ]
            return layout
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.showsVerticalScrollIndicator = false
        collectionView.delaysContentTouches = false
        collectionView.allowsSelection = true
        collectionView.keyboardDismissMode = .onDrag
        collectionView.register(PosterCell.self, forCellWithReuseIdentifier: PosterCell.reuseID)
        collectionView.register(NoticeCell.self, forCellWithReuseIdentifier: NoticeCell.reuseID)
        collectionView.register(SectionHeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: SectionHeaderView.reuseID)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 6),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func buildHint() {
        hintContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintContainer)

        hintLabel.text = "多平台一起搜"
        hintLabel.font = Theme.font(ofSize: 15, weight: .semibold)
        hintLabel.textColor = Theme.textSecondary
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintContainer.addSubview(hintLabel)

        hotStack.axis = .vertical
        hotStack.spacing = 10
        hotStack.translatesAutoresizingMaskIntoConstraints = false
        hintContainer.addSubview(hotStack)

        var row: UIStackView?
        for (index, word) in hotWords.enumerated() {
            if index % 3 == 0 {
                let newRow = UIStackView()
                newRow.axis = .horizontal
                newRow.spacing = 10
                hotStack.addArrangedSubview(newRow)
                row = newRow
            }
            let chip = makeChip(title: word, selected: false, accent: Theme.appAccent, target: self, action: #selector(hotTapped(_:)))
            chip.accessibilityIdentifier = word
            row?.addArrangedSubview(chip)
        }

        NSLayoutConstraint.activate([
            hintContainer.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 16),
            hintContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            hintContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            hintLabel.topAnchor.constraint(equalTo: hintContainer.topAnchor),
            hintLabel.leadingAnchor.constraint(equalTo: hintContainer.leadingAnchor),
            hotStack.topAnchor.constraint(equalTo: hintLabel.bottomAnchor, constant: 14),
            hotStack.leadingAnchor.constraint(equalTo: hintContainer.leadingAnchor),
            hotStack.trailingAnchor.constraint(lessThanOrEqualTo: hintContainer.trailingAnchor),
            hotStack.bottomAnchor.constraint(equalTo: hintContainer.bottomAnchor)
        ])
    }

    @objc private func hotTapped(_ sender: UIButton) {
        guard let word = sender.accessibilityIdentifier else { return }
        searchBar.text = word
        searchBar.resignFirstResponder()
        runSearch(word)
    }

    private func runSearch(_ text: String) {
        searchWork?.cancel()
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        lastQuery = query
        guard !query.isEmpty else {
            sections = []
            collectionView.reloadData()
            hintContainer.isHidden = false
            spinner.stopAnimating()
            return
        }
        hintContainer.isHidden = true
        spinner.startAnimating()
        let work = DispatchWorkItem { [weak self] in
            let modes = PlatformCatalog.shared.platforms.filter { $0.supportsSearch }.map { $0.id }
            CoreAPI.shared.search(text: query, modes: modes) { result in
                guard let self, self.lastQuery == query else { return }
                self.spinner.stopAnimating()
                switch result {
                case .success(let sections):
                    self.sections = sections
                case .failure(let error):
                    self.sections = []
                    showToast(error.localizedDescription, in: self.view)
                }
                self.collectionView.reloadData()
            }
        }
        searchWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    private func itemCount(in section: SearchSection) -> Int {
        let items = section.items ?? []
        return items.isEmpty ? 1 : items.count
    }
}

extension SearchViewController: UISearchBarDelegate {
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        runSearch(searchText)
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

extension SearchViewController: UICollectionViewDataSource, UICollectionViewDelegate {
    func numberOfSections(in collectionView: UICollectionView) -> Int { sections.count }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        itemCount(in: sections[section])
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let section = sections[indexPath.section]
        let items = section.items ?? []
        if items.isEmpty {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: NoticeCell.reuseID, for: indexPath) as! NoticeCell
            let title = section.error?.isEmpty == false ? "\(Theme.name(for: section.source)) 没有响应" : "没有结果"
            cell.configure(title: title, detail: section.error ?? "换个关键词试试", action: nil) {}
            return cell
        }
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PosterCell.reuseID, for: indexPath) as! PosterCell
        if let card = items[safe: indexPath.item] { cell.configure(card: card) }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: SectionHeaderView.reuseID, for: indexPath) as! SectionHeaderView
        let section = sections[indexPath.section]
        let count = (section.items ?? []).count
        header.configure(title: section.label?.isEmpty == false ? section.label! : Theme.name(for: section.source),
                         subtitle: count > 0 ? "\(count) 个结果" : "")
        return header
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: false)
        let section = sections[indexPath.section]
        guard let card = (section.items ?? [])[safe: indexPath.item] else { return }
        navigationController?.pushViewController(DetailViewController(mode: card.source, card: card), animated: true)
    }
}
