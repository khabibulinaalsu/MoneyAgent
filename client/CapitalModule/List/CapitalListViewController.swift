import UIKit

final class CapitalListViewController: UIViewController {
    private let interactor: CapitalListBusinessLogic
    private var sections: [CapitalAssetSectionUIModel] = []
    private var collapsedSectionIDs = Set<AssetSection>()
    private var selectedFilter: CapitalAssetStateFilter = .active
    
    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        return tableView
    }()
    
    private let refreshControl = UIRefreshControl()
    
    private let headerView = CapitalSummaryHeaderView()
    
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "Ассетов пока нет"
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    init(interactor: CapitalListBusinessLogic) {
        self.interactor = interactor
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

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeaderSize()
    }
    
    func reload() {
        refreshControl.beginRefreshing()
        interactor.reload()
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Капитал"
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: selectedFilter.title,
            menu: makeFilterMenu()
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addButtonTapped)
        )
        
        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)
        
        tableView.dataSource = self
        tableView.delegate = self
        tableView.refreshControl = refreshControl
        let initialHeaderWidth = view.bounds.width > 0 ? view.bounds.width : UIScreen.main.bounds.width
        headerView.frame = CGRect(x: 0, y: 0, width: initialHeaderWidth, height: 1)
        tableView.tableHeaderView = headerView
        tableView.register(
            CapitalAssetSectionHeaderView.self,
            forHeaderFooterViewReuseIdentifier: CapitalAssetSectionHeaderView.reuseIdentifier
        )
        refreshControl.addTarget(self, action: #selector(refreshControlValueChanged), for: .valueChanged)
        
        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            emptyStateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
    }
    
    private func updateHeaderSize() {
        let width = tableView.bounds.width
        guard width > 0 else { return }
        
        let targetSize = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)
        let size = headerView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        
        if headerView.frame.size.height != size.height {
            headerView.frame = CGRect(origin: .zero, size: CGSize(width: width, height: size.height))
            tableView.tableHeaderView = headerView
        }
    }
    
    @objc private func addButtonTapped() {
        interactor.addAsset()
    }
    
    @objc private func refreshControlValueChanged() {
        reload()
    }

    private func updateFilterButton() {
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: selectedFilter.title,
            menu: makeFilterMenu()
        )
    }

    private func makeFilterMenu() -> UIMenu {
        UIMenu(children: CapitalAssetStateFilter.allCases.map { filter in
            UIAction(
                title: filter.title,
                state: filter == selectedFilter ? .on : .off
            ) { [weak self] _ in
                guard self?.selectedFilter != filter else {
                    return
                }

                self?.selectedFilter = filter
                self?.updateFilterButton()
                self?.interactor.selectFilter(filter)
            }
        })
    }

    private func isSectionCollapsed(at sectionIndex: Int) -> Bool {
        collapsedSectionIDs.contains(sections[sectionIndex].id)
    }

    private func toggleSection(at sectionIndex: Int) {
        let sectionID = sections[sectionIndex].id

        if collapsedSectionIDs.contains(sectionID) {
            collapsedSectionIDs.remove(sectionID)
        } else {
            collapsedSectionIDs.insert(sectionID)
        }

        tableView.reloadSections(IndexSet(integer: sectionIndex), with: .automatic)
    }
}

extension CapitalListViewController: CapitalListDisplayLogic {
    func display(state: CapitalListViewState) {
        refreshControl.endRefreshing()
        
        switch state {
        case .loading:
            emptyStateLabel.isHidden = true
            tableView.isHidden = true
        case .content(let viewModel):
            selectedFilter = viewModel.selectedFilter
            sections = viewModel.sections
            let sectionIDs = Set(sections.map(\.id))
            collapsedSectionIDs = collapsedSectionIDs.intersection(sectionIDs)
            updateFilterButton()
            headerView.configure(with: viewModel.summary)
            tableView.isHidden = false
            emptyStateLabel.isHidden = true
            tableView.reloadData()
            updateHeaderSize()
        case .empty(let filter):
            selectedFilter = filter
            sections = []
            collapsedSectionIDs.removeAll()
            tableView.reloadData()
            tableView.isHidden = false
            updateFilterButton()
            headerView.configure(with: CapitalSummaryUIModel(title: "Капитал", amountText: "Нет оценки"))
            updateHeaderSize()
            emptyStateLabel.text = filter.emptyTitle
            emptyStateLabel.isHidden = false
        case .error(let message):
            sections = []
            collapsedSectionIDs.removeAll()
            tableView.reloadData()
            tableView.isHidden = false
            emptyStateLabel.text = message
            emptyStateLabel.isHidden = false
        }
    }
}

extension CapitalListViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection sectionIndex: Int) -> Int {
        guard !isSectionCollapsed(at: sectionIndex) else {
            return 0
        }

        return sections[sectionIndex].cells.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: CapitalAssetTableViewCell = tableView.dequeueReusableCell(at: indexPath)
        cell.configure(with: sections[indexPath.section].cells[indexPath.row])
        return cell
    }

}

extension CapitalListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        interactor.selectAsset(id: sections[indexPath.section].cells[indexPath.row].id)
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection sectionIndex: Int) -> UIView? {
        guard let header = tableView.dequeueReusableHeaderFooterView(
            withIdentifier: CapitalAssetSectionHeaderView.reuseIdentifier
        ) as? CapitalAssetSectionHeaderView else {
            return nil
        }

        let section = sections[sectionIndex]
        header.configure(
            title: section.title,
            count: section.cells.count,
            isExpanded: !isSectionCollapsed(at: sectionIndex)
        )
        header.onToggle = { [weak self] in
            self?.toggleSection(at: sectionIndex)
        }

        return header
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, estimatedHeightForHeaderInSection section: Int) -> CGFloat {
        48
    }
}

private final class CapitalSummaryHeaderView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()
    
    private let amountLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .largeTitle)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [titleLabel, amountLabel])
        stackView.axis = .vertical
        stackView.spacing = 6
        return stackView
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with summary: CapitalSummaryUIModel) {
        titleLabel.text = summary.title
        amountLabel.text = summary.amountText
    }
    
    private func setupUI() {
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false

        let leadingConstraint = stackView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20)
        leadingConstraint.priority = .defaultHigh

        let trailingConstraint = stackView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20)
        trailingConstraint.priority = .defaultHigh

        let bottomConstraint = stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -18)
        bottomConstraint.priority = .defaultHigh

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 24),
            leadingConstraint,
            trailingConstraint,
            bottomConstraint
        ])
    }
}

private final class CapitalAssetSectionHeaderView: UITableViewHeaderFooterView {
    static let reuseIdentifier = String(describing: CapitalAssetSectionHeaderView.self)

    var onToggle: (() -> Void)?

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.numberOfLines = 1
        return label
    }()

    private let countLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        return label
    }()

    private let chevronImageView: UIImageView = {
        let imageView = UIImageView(image: .chevronDown)
        imageView.tintColor = .secondaryLabel
        imageView.contentMode = .scaleAspectFit
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
        return imageView
    }()

    private lazy var titleStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [titleLabel, countLabel])
        stackView.axis = .vertical
        stackView.spacing = 2
        return stackView
    }()

    private lazy var contentStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [titleStackView, chevronImageView])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 12
        return stackView
    }()

    override init(reuseIdentifier: String?) {
        super.init(reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onToggle = nil
        titleLabel.text = nil
        countLabel.text = nil
        chevronImageView.transform = .identity
        accessibilityLabel = nil
        accessibilityValue = nil
    }

    func configure(title: String, count: Int, isExpanded: Bool) {
        titleLabel.text = title
        countLabel.text = "\(count) \(assetCountWord(for: count))"
        chevronImageView.transform = isExpanded
            ? .identity
            : CGAffineTransform(rotationAngle: -.pi / 2)
        accessibilityLabel = title
        accessibilityValue = isExpanded ? "Развернуто" : "Свернуто"
    }

    override func accessibilityActivate() -> Bool {
        onToggle?()
        return true
    }

    private func setupUI() {
        contentView.backgroundColor = .systemBackground
        contentView.addSubview(contentStackView)

        let tapGestureRecognizer = UITapGestureRecognizer(target: self, action: #selector(headerTapped))
        contentView.addGestureRecognizer(tapGestureRecognizer)

        isAccessibilityElement = true
        accessibilityTraits = [.button, .header]

        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            contentStackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10),
            contentStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            contentStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            contentStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),

            chevronImageView.widthAnchor.constraint(equalToConstant: 16),
            chevronImageView.heightAnchor.constraint(equalTo: chevronImageView.widthAnchor)
        ])
    }

    @objc private func headerTapped() {
        onToggle?()
    }

    private func assetCountWord(for count: Int) -> String {
        let lastTwoDigits = count % 100

        if (11...14).contains(lastTwoDigits) {
            return "ассетов"
        }

        switch count % 10 {
        case 1:
            return "ассет"
        case 2...4:
            return "ассета"
        default:
            return "ассетов"
        }
    }
}
