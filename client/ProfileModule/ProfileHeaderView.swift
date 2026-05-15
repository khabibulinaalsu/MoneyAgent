import UIKit

final class ProfileHeaderView: UIView {
    private enum Constants {
        static let avatarSize: CGFloat = 96
    }
    
    private let avatarImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.backgroundColor = .secondarySystemFill
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.masksToBounds = true
        imageView.layer.cornerRadius = Constants.avatarSize / 2
        imageView.layer.borderWidth = 1
        imageView.layer.borderColor = UIColor.separator.cgColor
        imageView.tintColor = .secondaryLabel
        return imageView
    }()
    
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title2)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(avatarData: Data?, displayName: String) {
        nameLabel.text = displayName
        
        if let avatarData,
           let image = UIImage(data: avatarData) {
            avatarImageView.image = image
            avatarImageView.contentMode = .scaleAspectFill
        } else {
            let configuration = UIImage.SymbolConfiguration(pointSize: 42, weight: .regular)
            avatarImageView.image = UIImage.profile?.withConfiguration(configuration)
            avatarImageView.contentMode = .center
        }
    }
    
    private func setupUI() {
        let stackView = UIStackView(arrangedSubviews: [avatarImageView, nameLabel])
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 12
        stackView.isLayoutMarginsRelativeArrangement = true
        stackView.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 24,
            leading: 20,
            bottom: 20,
            trailing: 20
        )
        
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        avatarImageView.translatesAutoresizingMaskIntoConstraints = false

        let leadingConstraint = stackView.leadingAnchor.constraint(equalTo: leadingAnchor)
        leadingConstraint.priority = .defaultHigh

        let trailingConstraint = stackView.trailingAnchor.constraint(equalTo: trailingAnchor)
        trailingConstraint.priority = .defaultHigh

        let bottomConstraint = stackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        bottomConstraint.priority = .defaultHigh

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            leadingConstraint,
            trailingConstraint,
            bottomConstraint,
            avatarImageView.widthAnchor.constraint(equalToConstant: Constants.avatarSize),
            avatarImageView.heightAnchor.constraint(equalTo: avatarImageView.widthAnchor)
        ])
        
    }
}
