import UIKit

final class CapitalDetailViewController: UIViewController {
    private enum Constants {
        static let horizontalInset: CGFloat = 20
        static let iconSize: CGFloat = 96
    }

    private let interactor: CapitalDetailBusinessLogic
    private let onArchive: () -> Void
    private let onUnarchive: () -> Void
    private let onDelete: () -> Void
    private let onEdit: (UUID) -> Void
    private var currentModel: AssetDetailModel?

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

    private lazy var deleteButton: UIButton = makeActionButton(
        image: .trash,
        accessibilityLabel: "Удалить"
    )

    private lazy var editButton: UIButton = makeActionButton(
        image: .edit,
        accessibilityLabel: "Редактировать"
    )

    private lazy var archiveButton: UIButton = makeActionButton(
        image: .archive,
        accessibilityLabel: "Архивировать"
    )

    private lazy var unarchiveButton: UIButton = makeActionButton(
        image: .unarchive,
        accessibilityLabel: "Разархивировать"
    )

    private let iconView = AssetDetailIconView(size: Constants.iconSize)

    private let kindLabel: UILabel = {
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

    private let valueLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 26, weight: .bold)
        label.numberOfLines = 1
        label.textAlignment = .center
        label.textColor = .label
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
        interactor: CapitalDetailBusinessLogic,
        onArchive: @escaping () -> Void,
        onUnarchive: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onEdit: @escaping (UUID) -> Void
    ) {
        self.interactor = interactor
        self.onArchive = onArchive
        self.onUnarchive = onUnarchive
        self.onDelete = onDelete
        self.onEdit = onEdit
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

    func reloadDetails() {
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
            kindLabel,
            iconView,
            titleLabel,
            valueLabel
        ])

        headerStackView.axis = .vertical
        headerStackView.spacing = 20
        headerStackView.alignment = .center

        archiveButton.addTarget(self, action: #selector(archiveButtonTapped), for: .touchUpInside)
        unarchiveButton.addTarget(self, action: #selector(unarchiveButtonTapped), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
        editButton.addTarget(self, action: #selector(editButtonTapped), for: .touchUpInside)
        actionsStackView.addArrangedSubview(editButton)
        actionsStackView.addArrangedSubview(archiveButton)
        actionsStackView.addArrangedSubview(unarchiveButton)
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

    private func configure(with model: AssetDetailModel) {
        iconView.configure(iconName: model.iconName, tintColor: model.tintColor)
        kindLabel.text = model.kindTitle
        titleLabel.text = model.title
        valueLabel.text = model.valueText
        archiveButton.isHidden = !model.canArchive
        unarchiveButton.isHidden = !model.canUnarchive

        metadataStackView.arrangedSubviews.forEach { view in
            metadataStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        model.metadataRows.forEach { row in
            metadataStackView.addArrangedSubview(CapitalDetailMetadataRowView(row: row))
        }

        metadataStackView.addArrangedSubview(CapitalDetailSwitchRowView(
            title: "Учитывать в капитале",
            isOn: model.isIncludedInNetWorth
        ))
        metadataStackView.addArrangedSubview(CapitalDetailSwitchRowView(
            title: "Ручные транзакции",
            isOn: model.canAddManualTransaction
        ))
    }

    @objc private func archiveButtonTapped() {
        guard let model = currentModel else {
            return
        }

        let alert = UIAlertController(
            title: "Архивировать ассет?",
            message: model.title,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Архивировать", style: .default) { [weak self] _ in
            self?.interactor.archiveAsset(id: model.id)
        })
        present(alert, animated: true)
    }

    @objc private func unarchiveButtonTapped() {
        guard let model = currentModel else {
            return
        }

        let alert = UIAlertController(
            title: "Разархивировать ассет?",
            message: model.title,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Разархивировать", style: .default) { [weak self] _ in
            self?.interactor.unarchiveAsset(id: model.id)
        })
        present(alert, animated: true)
    }

    @objc private func deleteButtonTapped() {
        guard let model = currentModel else {
            return
        }

        let alert = UIAlertController(
            title: "Удалить ассет?",
            message: model.title,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Удалить", style: .destructive) { [weak self] _ in
            self?.interactor.deleteAsset(id: model.id)
        })
        present(alert, animated: true)
    }

    @objc private func editButtonTapped() {
        guard let model = currentModel else {
            return
        }

        onEdit(model.id)
    }
}

extension CapitalDetailViewController: CapitalDetailDisplayLogic {
    func display(state: CapitalDetailViewState) {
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
            updatePreferredSheetHeight()
        case .archived:
            onArchive()
            dismiss(animated: true)
        case .unarchived:
            onUnarchive()
            dismiss(animated: true)
        case .deleted:
            onDelete()
            dismiss(animated: true)
        case .error(let message):
            stateLabel.text = message
            stateLabel.isHidden = false
            scrollView.isHidden = true
            updatePreferredSheetHeight()
        }
    }

    private func updatePreferredSheetHeight() {
        view.setNeedsLayout()
        view.layoutIfNeeded()
        sheetPresentationController?.animateChanges {
            sheetPresentationController?.invalidateDetents()
        }
    }
}

private final class AssetDetailIconView: UIView {
    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let size: CGFloat

    init(size: CGFloat) {
        self.size = size
        super.init(frame: .zero)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(iconName: String, tintColor: UIColor) {
        imageView.image = UIImage(systemName: iconName) ?? .capitalFill
        imageView.tintColor = tintColor
        backgroundColor = tintColor.withAlphaComponent(0.15)
    }

    private func setupUI() {
        layer.cornerRadius = size * 0.3
        addSubview(imageView)

        translatesAutoresizingMaskIntoConstraints = false
        imageView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: size),
            heightAnchor.constraint(equalTo: widthAnchor),

            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: size * 0.62),
            imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor)
        ])
    }
}

private final class CapitalDetailMetadataRowView: UIView {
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

    init(row: AssetDetailMetadataRow) {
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

private final class CapitalDetailSwitchRowView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        return label
    }()

    private let valueSwitch: UISwitch = {
        let valueSwitch = UISwitch()
        valueSwitch.isUserInteractionEnabled = false
        return valueSwitch
    }()

    init(title: String, isOn: Bool) {
        super.init(frame: .zero)
        titleLabel.text = title
        valueSwitch.isOn = isOn
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = .secondarySystemBackground

        let stackView = UIStackView(arrangedSubviews: [titleLabel, valueSwitch])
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
