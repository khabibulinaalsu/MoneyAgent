import UIKit

final class TransactionDetailViewController: UIViewController {
    private enum Constants {
        static let horizontalInset: CGFloat = 20
        static let iconSize: CGFloat = 96
    }
    
    private let interactor: TransactionDetailBusinessLogic
    private let onEdit: (UUID) -> Void
    private let onDelete: () -> Void
    private var currentModel: TransactionDetailModel?
    
    private let scrollView = UIScrollView()
    
    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 20
        stackView.alignment = .fill
        return stackView
    }()
    
    private let actionsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.spacing = 8
        stackView.alignment = .center
        stackView.distribution = .fill
        return stackView
    }()
    
    private lazy var editButton: UIButton = makeActionButton(
        image: .edit,
        accessibilityLabel: "Редактировать"
    )
    
    private lazy var deleteButton: UIButton = makeActionButton(
        image: .trash,
        accessibilityLabel: "Удалить"
    )
    
    private let categoryIconView = CategoryIconView(size: Constants.iconSize)
    
    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        label.textAlignment = .center
        return label
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title2)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }()
    
    private let primaryAmountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 26, weight: .bold)
        label.numberOfLines = 1
        label.textAlignment = .center
        return label
    }()
    
    private let secondaryAmountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 26, weight: .bold)
        label.numberOfLines = 1
        label.textAlignment = .center
        return label
    }()
    
    private let metadataStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 1
        stackView.alignment = .fill
        stackView.layer.cornerRadius = 18
        stackView.clipsToBounds = true
        return stackView
    }()
    
    private let stateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    init(
        interactor: TransactionDetailBusinessLogic,
        onEdit: @escaping (UUID) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.interactor = interactor
        self.onEdit = onEdit
        self.onDelete = onDelete
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        interactor.viewDidLoad()
    }
    
    func fittingHeight(for width: CGFloat) -> CGFloat {
        loadViewIfNeeded()
        
        let contentWidth = max(0, width - Constants.horizontalInset * 2)
        let targetSize = CGSize(width: contentWidth, height: UIView.layoutFittingCompressedSize.height)
        let contentHeight = contentStackView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        
        let topInset = view.safeAreaInsets.top + 24
        let bottomInset = view.safeAreaInsets.bottom + 24
        return ceil(contentHeight + topInset + bottomInset)
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        view.addSubview(scrollView)
        view.addSubview(stateLabel)
        scrollView.addSubview(contentStackView)
        
        let headerStackView = UIStackView(arrangedSubviews: [
            dateLabel,
            categoryIconView,
            titleLabel,
            primaryAmountLabel,
            secondaryAmountLabel
        ])
        
        headerStackView.axis = .vertical
        headerStackView.spacing = 20
        headerStackView.alignment = .center
        
        editButton.addTarget(self, action: #selector(editButtonTapped), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
        actionsStackView.addArrangedSubview(editButton)
        actionsStackView.addArrangedSubview(deleteButton)
        
        let actionsContainerView = UIView()
        actionsContainerView.addSubview(actionsStackView)
        
        contentStackView.addArrangedSubview(actionsContainerView)
        contentStackView.addArrangedSubview(headerStackView)
        contentStackView.addArrangedSubview(metadataStackView)
        
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        actionsStackView.translatesAutoresizingMaskIntoConstraints = false
        stateLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            stateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            stateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
            
            actionsStackView.topAnchor.constraint(equalTo: actionsContainerView.topAnchor),
            actionsStackView.leadingAnchor.constraint(greaterThanOrEqualTo: actionsContainerView.leadingAnchor),
            actionsStackView.trailingAnchor.constraint(equalTo: actionsContainerView.trailingAnchor),
            actionsStackView.bottomAnchor.constraint(equalTo: actionsContainerView.bottomAnchor),
            
            contentStackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            contentStackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Constants.horizontalInset),
            contentStackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Constants.horizontalInset),
            contentStackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -Constants.horizontalInset * 2)
        ])
    }
    
    private func makeActionButton(image: UIImage?, accessibilityLabel: String) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        var configuration = UIButton.Configuration.plain()
        configuration.image = image
        configuration.baseForegroundColor = .label
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
        button.configuration = configuration
        button.accessibilityLabel = accessibilityLabel
        
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 40),
            button.heightAnchor.constraint(equalToConstant: 40)
        ])
        
        return button
    }
    
    private func configure(with model: TransactionDetailModel) {
        categoryIconView.configure(with: model.category)
        dateLabel.text = model.dateText
        titleLabel.text = model.title
        configureAmountDetails(model.amountDetails)
        
        metadataStackView.arrangedSubviews.forEach { view in
            metadataStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        
        model.metadataRows.forEach { row in
            metadataStackView.addArrangedSubview(TransactionDetailMetadataRowView(row: row))
        }
        
        metadataStackView.addArrangedSubview(TransactionDetailAnalyticsRowView(isOn: model.isIncludedInAnalytics))
    }
    
    @objc private func editButtonTapped() {
        guard let id = currentModel?.id else {
            return
        }
        
        interactor.editTransaction(id: id)
    }
    
    @objc private func deleteButtonTapped() {
        guard let id = currentModel?.id else {
            return
        }
        
        let alert = UIAlertController(
            title: "Удалить транзакцию?",
            message: currentModel?.title,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Удалить", style: .destructive) { [weak self] _ in
            self?.interactor.deleteTransaction(id: id)
        })
        present(alert, animated: true)
    }
    
    private func configureAmountDetails(_ amountDetails: TransactionDetailAmountDetails) {
        switch amountDetails {
        case .operation(let amount):
            primaryAmountLabel.text = amount
            primaryAmountLabel.textColor = .label
            secondaryAmountLabel.isHidden = true
        case .transfer(let source, let destination):
            primaryAmountLabel.text = source
            primaryAmountLabel.textColor = .label
            secondaryAmountLabel.text = destination
            secondaryAmountLabel.textColor = .label
            secondaryAmountLabel.isHidden = false
        }
    }
}

extension TransactionDetailViewController: TransactionDetailDisplayLogic {
    func display(state: TransactionDetailViewState) {
        switch state {
        case .loading:
            currentModel = nil
            stateLabel.text = "Загрузка..."
            stateLabel.isHidden = false
            scrollView.isHidden = true
        case .content(let model):
            currentModel = model
            stateLabel.isHidden = true
            scrollView.isHidden = false
            configure(with: model)
        case .edit(let id):
            onEdit(id)
        case .deleted:
            onDelete()
            dismiss(animated: true)
        case .error(let message):
            stateLabel.text = message
            stateLabel.isHidden = false
            scrollView.isHidden = true
        }
    }
}

private final class TransactionDetailMetadataRowView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()
    
    private let valueLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.textAlignment = .right
        label.numberOfLines = 0
        return label
    }()
    
    init(row: TransactionDetailMetadataRow) {
        super.init(frame: .zero)
        titleLabel.text = row.title
        valueLabel.text = row.value
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        backgroundColor = .secondarySystemBackground
        
        let stackView = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        stackView.axis = .horizontal
        stackView.spacing = 16
        stackView.alignment = .firstBaseline
        
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }
}

private final class TransactionDetailAnalyticsRowView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Учитывать в аналитике"
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        return label
    }()
    
    private let analyticsSwitch: UISwitch = {
        let analyticsSwitch = UISwitch()
        analyticsSwitch.isUserInteractionEnabled = false
        return analyticsSwitch
    }()
    
    init(isOn: Bool) {
        super.init(frame: .zero)
        analyticsSwitch.isOn = isOn
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        backgroundColor = .secondarySystemBackground
        
        let stackView = UIStackView(arrangedSubviews: [titleLabel, analyticsSwitch])
        stackView.axis = .horizontal
        stackView.spacing = 16
        stackView.alignment = .center
        
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }
}
