import UIKit

final class MusicViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        navigationItem.title = "音乐"

        let header = PageHeaderView(title: "音乐", subtitle: "播放队列、歌单与每日推荐")
        let empty = EmptyPageView(
            symbol: "music.note",
            title: "还没有音乐源",
            detail: "接上本地音乐或音乐插件后，播放队列和推荐歌单会出现在这里。",
            actionTitle: "去资源"
        ) {
            AppRouter.selectTab?(3)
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
