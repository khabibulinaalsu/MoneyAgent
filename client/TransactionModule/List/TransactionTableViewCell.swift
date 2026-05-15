import UIKit

final class TransactionTableViewCell: UITableViewCell {
    private enum Constants {
        static let leadingInset: CGFloat = 16
        static let trailingInset: CGFloat = 16
        static let verticalInset: CGFloat = 10
        static let iconSize: CGFloat = 52
    }
    
    private let categoryIconView = CategoryIconView(size: Constants.iconSize)
    
    private let operationTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 1
        return label
    }()
    
    private let primaryAmountLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .right
        label.numberOfLines = 1
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
    }()
    
    private let transferTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 1
        return label
    }()
    
    private let sourceTransferRow = TransferRowView()
    private let destinationTransferRow = TransferRowView()
    
    private lazy var operationRowStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [operationTitleLabel, primaryAmountLabel])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
        return stackView
    }()
    
    private lazy var transferStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [transferTitleLabel, sourceTransferRow, destinationTransferRow])
        stackView.axis = .vertical
        stackView.spacing = 5
        stackView.alignment = .fill
        return stackView
    }()
    
    private lazy var textStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [operationRowStackView, transferStackView])
        stackView.axis = .vertical
        stackView.spacing = 0
        stackView.alignment = .fill
        return stackView
    }()
    
    private lazy var contentStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [categoryIconView, textStackView])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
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
        categoryIconView.reset()
        operationTitleLabel.text = nil
        transferTitleLabel.text = nil
        primaryAmountLabel.text = nil
        primaryAmountLabel.textColor = nil
        sourceTransferRow.reset()
        destinationTransferRow.reset()
        operationRowStackView.isHidden = false
        transferStackView.isHidden = true
        contentStackView.alignment = .center
    }
    
    func configure(with model: TransactionCellModel) {
        operationTitleLabel.text = model.title
        transferTitleLabel.text = model.title
        categoryIconView.configure(with: model.category)
        
        switch model.details {
        case .operation(let amount):
            configureOperation(amount)
        case .transfer(let sourceAssetName, let sourceAmount, let destinationAssetName, let destinationAmount):
            configureTransfer(
                sourceAssetName: sourceAssetName,
                sourceAmount: sourceAmount,
                destinationAssetName: destinationAssetName,
                destinationAmount: destinationAmount
            )
        }
    }
    
    private func setupUI() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        
        contentView.addSubview(contentStackView)
        transferStackView.isHidden = true
        
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            contentStackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Constants.verticalInset),
            contentStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Constants.leadingInset),
            contentStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Constants.trailingInset),
            contentStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Constants.verticalInset)
        ])
    }
    
    private func configureOperation(_ amount: TransactionAmountUIModel) {
        operationRowStackView.isHidden = false
        transferStackView.isHidden = true
        contentStackView.alignment = .center
        primaryAmountLabel.text = amount.text
        primaryAmountLabel.textColor = amount.color
    }
    
    private func configureTransfer(
        sourceAssetName: String,
        sourceAmount: TransactionAmountUIModel,
        destinationAssetName: String,
        destinationAmount: TransactionAmountUIModel
    ) {
        operationRowStackView.isHidden = true
        transferStackView.isHidden = false
        contentStackView.alignment = .top
        
        sourceTransferRow.configure(title: sourceAssetName, amount: sourceAmount)
        destinationTransferRow.configure(title: destinationAssetName, amount: destinationAmount)
    }
}

private final class TransferRowView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        return label
    }()
    
    private let amountLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .right
        label.numberOfLines = 1
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
    }()
    
    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [titleLabel, amountLabel])
        stackView.axis = .horizontal
        stackView.spacing = 8
        stackView.alignment = .firstBaseline
        return stackView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(title: String, amount: TransactionAmountUIModel) {
        titleLabel.text = title
        amountLabel.text = amount.text
        amountLabel.textColor = amount.color
    }
    
    func reset() {
        titleLabel.text = nil
        amountLabel.text = nil
        amountLabel.textColor = nil
    }
    
    private func setupUI() {
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}
