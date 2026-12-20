import UIKit

/// A poster card: cover, platform pill, caption and an episode badge. Used by
/// the home rails, the mixed grid and search results.
final class PosterCell: UICollectionViewCell {
    static let reuseID = "PosterCell"

    private let cover = UIImageView()
    private let shadow = CAGradientLayer()
    private let platformPill = UIView()
    private let platformDot = UIView()
    private let platformLabel = UILabel()
    private let badge = UILabel()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let progressTrack = UIView()
    private let progressFill = UIView()
    private var progressWidth: NSLayoutConstraint?
    private var coverAspect: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        contentView.isUserInteractionEnabled = true
        clipsToBounds = false

        cover.contentMode = .scaleAspectFill
        cover.clipsToBounds = true
        cover.layer.cornerRadius = Theme.posterCorner
        cover.layer.cornerCurve = .continuous
        cover.backgroundColor = Theme.card
        cover.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cover)

        cover.layer.addSublayer(shadow)
        shadow.colors = [UIColor.clear.cgColor, UIColor(white: 0, alpha: 0.55).cgColor]
        shadow.locations = [0.55, 1]

        platformPill.backgroundColor = UIColor(white: 0, alpha: 0.55)
        platformPill.layer.cornerRadius = 9
        platformPill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(platformPill)

        platformDot.layer.cornerRadius = 3
        platformDot.translatesAutoresizingMaskIntoConstraints = false
        platformPill.addSubview(platformDot)

        platformLabel.font = Theme.font(ofSize: 10, weight: .semibold)
        platformLabel.textColor = .white
        platformLabel.translatesAutoresizingMaskIntoConstraints = false
        platformPill.addSubview(platformLabel)

        badge.font = Theme.font(ofSize: 10, weight: .semibold)
        badge.textColor = .white
        badge.textAlignment = .center
        badge.backgroundColor = UIColor(white: 0, alpha: 0.62)
        badge.layer.cornerRadius = 8
        badge.layer.masksToBounds = true
        badge.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(badge)

        titleLabel.font = Theme.exactFont(ofSize: 14, weight: .medium)
        titleLabel.textColor = Theme.textPrimary
        titleLabel.numberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)

        subtitleLabel.font = Theme.exactFont(ofSize: 12, weight: .regular)
        subtitleLabel.textColor = Theme.textSecondary
        subtitleLabel.numberOfLines = 1
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(subtitleLabel)

        progressTrack.backgroundColor = UIColor(white: 1, alpha: 0.18)
        progressTrack.layer.cornerRadius = 1
        progressTrack.isHidden = true
        progressTrack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(progressTrack)

        progressFill.backgroundColor = Theme.appAccent
        progressFill.layer.cornerRadius = 1
        progressFill.translatesAutoresizingMaskIntoConstraints = false
        progressTrack.addSubview(progressFill)

        let aspect = cover.heightAnchor.constraint(equalTo: cover.widthAnchor, multiplier: 1.5)
        coverAspect = aspect
        NSLayoutConstraint.activate([
            cover.topAnchor.constraint(equalTo: contentView.topAnchor),
            cover.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            aspect,

            platformPill.leadingAnchor.constraint(equalTo: cover.leadingAnchor, constant: 6),
            platformPill.topAnchor.constraint(equalTo: cover.topAnchor, constant: 6),
            platformPill.heightAnchor.constraint(equalToConstant: 18),
            platformDot.leadingAnchor.constraint(equalTo: platformPill.leadingAnchor, constant: 7),
            platformDot.centerYAnchor.constraint(equalTo: platformPill.centerYAnchor),
            platformDot.widthAnchor.constraint(equalToConstant: 6),
            platformDot.heightAnchor.constraint(equalToConstant: 6),
            platformLabel.leadingAnchor.constraint(equalTo: platformDot.trailingAnchor, constant: 4),
            platformLabel.trailingAnchor.constraint(equalTo: platformPill.trailingAnchor, constant: -7),
            platformLabel.centerYAnchor.constraint(equalTo: platformPill.centerYAnchor),

            badge.trailingAnchor.constraint(equalTo: cover.trailingAnchor, constant: -6),
            badge.bottomAnchor.constraint(equalTo: cover.bottomAnchor, constant: -6),
            badge.heightAnchor.constraint(equalToConstant: 16),
            badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 28),

            progressTrack.leadingAnchor.constraint(equalTo: cover.leadingAnchor, constant: 8),
            progressTrack.trailingAnchor.constraint(equalTo: cover.trailingAnchor, constant: -8),
            progressTrack.bottomAnchor.constraint(equalTo: cover.bottomAnchor, constant: -4),
            progressTrack.heightAnchor.constraint(equalToConstant: 2),
            progressFill.leadingAnchor.constraint(equalTo: progressTrack.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressTrack.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressTrack.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: cover.bottomAnchor, constant: 7),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
        ])
        let fillWidth = progressFill.widthAnchor.constraint(equalToConstant: 0)
        progressWidth = fillWidth
        fillWidth.isActive = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shadow.frame = cover.bounds
        CATransaction.commit()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        cover.setImage(nil)
        titleLabel.text = nil
        subtitleLabel.text = nil
        badge.isHidden = true
        progressTrack.isHidden = true
    }

    func configure(card: MediaCard) {
        let accent = Theme.accent(for: card.source)
        platformDot.backgroundColor = accent
        platformLabel.text = Theme.shortName(for: card.source)
        titleLabel.text = card.displayTitle
        titleLabel.textColor = Theme.textPrimary

        var subtitle = card.subtitle ?? ""
        if subtitle.isEmpty, let score = card.score, !score.isEmpty {
            subtitle = "评分 \(score)"
        }
        if subtitle.isEmpty, let author = card.author, !author.isEmpty {
            subtitle = author
        }
        if subtitle.isEmpty, let total = card.totalEpisodes, total > 1 {
            subtitle = "全 \(total) 集"
        }
        subtitleLabel.text = subtitle

        var badgeText = card.badge ?? ""
        if badgeText.isEmpty, let total = card.totalEpisodes, total > 1 {
            badgeText = "\(total)集"
        }
        badge.text = badgeText.isEmpty ? nil : " \(badgeText) "
        badge.isHidden = badgeText.isEmpty

        progressTrack.isHidden = card.progress <= 0
        layoutIfNeeded()
        let width = progressTrack.bounds.width * CGFloat(card.progress)
        progressWidth?.constant = max(0, width)

        cover.setImage(CoreAPI.shared.imageURL(raw: card.cover, source: card.source))
    }

    /// A wide (16:9-ish) variant for search rows.
    func setAspect(_ multiplier: CGFloat) {
        coverAspect?.isActive = false
        let constraint = cover.heightAnchor.constraint(equalTo: cover.widthAnchor, multiplier: multiplier)
        constraint.isActive = true
        coverAspect = constraint
    }
}

/// The home's first screen: a full-bleed backdrop with the featured title.
final class HeroCell: UICollectionViewCell {
    static let reuseID = "HeroCell"

    private let cover = UIImageView()
    private let gradient = CAGradientLayer()
    private let platformPill = UIView()
    private let platformDot = UIView()
    private let platformLabel = UILabel()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let playPill = UIView()
    private let playIcon = UIImageView()
    private let playLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        contentView.layer.cornerRadius = 18
        contentView.layer.cornerCurve = .continuous
        contentView.clipsToBounds = true

        cover.contentMode = .scaleAspectFill
        cover.clipsToBounds = true
        cover.backgroundColor = Theme.card
        cover.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(cover)

        gradient.colors = [UIColor.clear.cgColor, UIColor(white: 0.02, alpha: 0.9).cgColor]
        gradient.locations = [0.3, 1]
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        cover.layer.addSublayer(gradient)

        platformPill.backgroundColor = UIColor(white: 0, alpha: 0.5)
        platformPill.layer.cornerRadius = 10
        platformPill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(platformPill)

        platformDot.layer.cornerRadius = 3.5
        platformDot.translatesAutoresizingMaskIntoConstraints = false
        platformPill.addSubview(platformDot)

        platformLabel.font = Theme.font(ofSize: 11, weight: .semibold)
        platformLabel.textColor = .white
        platformLabel.translatesAutoresizingMaskIntoConstraints = false
        platformPill.addSubview(platformLabel)

        titleLabel.font = Theme.exactFont(ofSize: 20, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)

        subtitleLabel.font = Theme.exactFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = UIColor(white: 1, alpha: 0.72)
        subtitleLabel.numberOfLines = 1
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(subtitleLabel)

        playPill.backgroundColor = UIColor(white: 1, alpha: 0.16)
        playPill.layer.borderWidth = 0.5
        playPill.layer.borderColor = UIColor(white: 1, alpha: 0.28).cgColor
        playPill.layer.cornerRadius = 16
        playPill.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(playPill)

        playIcon.image = UIImage(systemName: "play.fill")
        playIcon.tintColor = .white
        playIcon.translatesAutoresizingMaskIntoConstraints = false
        playPill.addSubview(playIcon)

        playLabel.text = "立即播放"
        playLabel.font = Theme.font(ofSize: 12, weight: .bold)
        playLabel.textColor = .white
        playLabel.translatesAutoresizingMaskIntoConstraints = false
        playPill.addSubview(playLabel)

        NSLayoutConstraint.activate([
            cover.topAnchor.constraint(equalTo: contentView.topAnchor),
            cover.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            cover.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            cover.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            platformPill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            platformPill.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            platformPill.heightAnchor.constraint(equalToConstant: 20),
            platformDot.leadingAnchor.constraint(equalTo: platformPill.leadingAnchor, constant: 8),
            platformDot.centerYAnchor.constraint(equalTo: platformPill.centerYAnchor),
            platformDot.widthAnchor.constraint(equalToConstant: 7),
            platformDot.heightAnchor.constraint(equalToConstant: 7),
            platformLabel.leadingAnchor.constraint(equalTo: platformDot.trailingAnchor, constant: 5),
            platformLabel.trailingAnchor.constraint(equalTo: platformPill.trailingAnchor, constant: -9),
            platformLabel.centerYAnchor.constraint(equalTo: platformPill.centerYAnchor),

            playPill.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            playPill.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -18),
            playPill.heightAnchor.constraint(equalToConstant: 34),
            playIcon.leadingAnchor.constraint(equalTo: playPill.leadingAnchor, constant: 13),
            playIcon.centerYAnchor.constraint(equalTo: playPill.centerYAnchor),
            playIcon.widthAnchor.constraint(equalToConstant: 11),
            playIcon.heightAnchor.constraint(equalToConstant: 12),
            playLabel.leadingAnchor.constraint(equalTo: playIcon.trailingAnchor, constant: 6),
            playLabel.trailingAnchor.constraint(equalTo: playPill.trailingAnchor, constant: -14),
            playLabel.centerYAnchor.constraint(equalTo: playPill.centerYAnchor),

            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            subtitleLabel.bottomAnchor.constraint(equalTo: playPill.topAnchor, constant: -10),

            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            titleLabel.bottomAnchor.constraint(equalTo: subtitleLabel.topAnchor, constant: -6)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = cover.bounds
        CATransaction.commit()
    }

    func configure(card: MediaCard, kicker: String) {
        cover.setImage(CoreAPI.shared.imageURL(raw: card.cover, source: card.source))
        platformDot.backgroundColor = Theme.accent(for: card.source)
        platformLabel.text = kicker.isEmpty ? Theme.name(for: card.source) : kicker
        titleLabel.text = card.displayTitle
        var parts: [String] = []
        if let subtitle = card.subtitle, !subtitle.isEmpty { parts.append(subtitle) }
        if let badge = card.badge, !badge.isEmpty { parts.append(badge) }
        if let score = card.score, !score.isEmpty { parts.append("评分 \(score)") }
        if let author = card.author, !author.isEmpty, parts.count < 2 { parts.append(author) }
        subtitleLabel.text = parts.joined(separator: "  ·  ")
    }
}

/// Section caption above a rail or a grid.
final class SectionHeaderView: UICollectionReusableView {
    static let reuseID = "SectionHeaderView"

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        titleLabel.font = Theme.exactFont(ofSize: 18, weight: .semibold)
        titleLabel.textColor = Theme.textPrimary
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        subtitleLabel.font = Theme.exactFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = Theme.textSecondary
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(subtitleLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.trailingAnchor, constant: 8),
            subtitleLabel.lastBaselineAnchor.constraint(equalTo: titleLabel.lastBaselineAnchor),
            subtitleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, subtitle: String = "") {
        titleLabel.text = title
        subtitleLabel.text = subtitle
    }
}

/// A small rounded chip (platform filter, channel filter).
func makeChip(title: String, selected: Bool, accent: UIColor, target: Any?, action: Selector) -> UIButton {
    let button = UIButton(type: .custom)
    button.setTitle(title, for: .normal)
    button.titleLabel?.font = Theme.exactFont(ofSize: 13, weight: .medium)
    button.contentEdgeInsets = UIEdgeInsets(top: 7, left: 14, bottom: 7, right: 14)
    button.layer.cornerRadius = 16
    button.layer.cornerCurve = .continuous
    button.layer.borderWidth = 1.0 / UIScreen.main.scale
    if selected {
        button.backgroundColor = accent
        button.setTitleColor(.white, for: .normal)
        button.layer.borderColor = UIColor.clear.cgColor
    } else {
        button.backgroundColor = Theme.elevated
        button.setTitleColor(Theme.textSecondary, for: .normal)
        button.layer.borderColor = Theme.separator.resolvedColor(with: button.traitCollection).cgColor
    }
    button.addTarget(target, action: action, for: .touchUpInside)
    return button
}
