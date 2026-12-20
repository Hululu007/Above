import UIKit

final class LibraryViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        navigationItem.title = "片库"

        let header = PageHeaderView(title: "片库", subtitle: "继续观看、收藏与片单")
        let empty = EmptyPageView(
            symbol: "rectangle.stack",
            title: "片库还是空的",
            detail: "看过的剧集、收藏的内容和自建片单会集中在这里。",
            actionTitle: "去发现"
        ) {
            AppRouter.selectTab?(0)
        }

        view.addSubview(header)
        view.addSubview(empty)
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            empty.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 10),
            empty.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            empty.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
}
