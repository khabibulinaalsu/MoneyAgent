import UIKit

final class CapitalAssetTableViewCell: UITableViewCell {
    private enum Constants {
        static let iconSize: CGFloat = 48
        static let verticalInset: CGFloat = 10
        static let horizontalInset: CGFloat = 16
    }
    
    private let iconContainerView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = Constants.iconSize * 0.3
        return view
    }()
    
    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 1
        return label
    }()
    
    private let detailsLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()
    
    private let valueLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.textAlignment = .right
        label.numberOfLines = 1
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        return label
    }()
    
    private lazy var textStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [nameLabel, detailsLabel, valueLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        return stackView
    }()
    
    private lazy var contentStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [iconContainerView, textStackView])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .top
        return stackView
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        iconImageView.image = nil
        iconImageView.tintColor = nil
        iconContainerView.backgroundColor = .clear
        nameLabel.text = nil
        detailsLabel.text = nil
        valueLabel.text = nil
    }
    
    func configure(with model: CapitalAssetCellUIModel) {
        iconImageView.image = UIImage(systemName: model.iconName) ?? .capitalFill
        iconImageView.tintColor = model.tintColor
        iconContainerView.backgroundColor = model.tintColor.withAlphaComponent(0.15)
        nameLabel.text = model.name
        detailsLabel.text = model.detailsText
        valueLabel.text = model.valueText
        valueLabel.isHidden = model.valueText.isEmpty
    }
    
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(contentStackView)
        iconContainerView.addSubview(iconImageView)
        
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        iconContainerView.translatesAutoresizingMaskIntoConstraints = false
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            iconContainerView.widthAnchor.constraint(equalToConstant: Constants.iconSize),
            iconContainerView.heightAnchor.constraint(equalTo: iconContainerView.widthAnchor),
            
            iconImageView.centerXAnchor.constraint(equalTo: iconContainerView.centerXAnchor),
            iconImageView.centerYAnchor.constraint(equalTo: iconContainerView.centerYAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: Constants.iconSize * 0.62),
            iconImageView.heightAnchor.constraint(equalTo: iconImageView.widthAnchor),
            
            contentStackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Constants.verticalInset),
            contentStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Constants.horizontalInset),
            contentStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Constants.horizontalInset),
            contentStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Constants.verticalInset)
        ])
    }
}
