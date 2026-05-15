import UIKit

final class TransactionListViewController: UIViewController {
    private let interactor: TransactionListBusinessLogic
    private var sections: [TransactionListSection] = []
    
    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        return tableView
    }()
    
    private let refreshControl = UIRefreshControl()
    
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "Транзакций пока нет"
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.isHidden = true
        return label
    }()
    
    init(interactor: TransactionListBusinessLogic) {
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
    
    func reload() {
        refreshControl.beginRefreshing()
        interactor.reload()
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Транзакции"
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
    
    private func updateEmptyState() {
        let isEmpty = sections.allSatisfy { $0.cells.isEmpty }
        emptyStateLabel.isHidden = !isEmpty
        tableView.isHidden = false
    }
    
    @objc private func addButtonTapped() {
        interactor.addTransaction()
    }
    
    @objc private func refreshControlValueChanged() {
        reload()
    }
}

extension TransactionListViewController: TransactionListDisplayLogic {
    func display(state: TransactionListViewState) {
        refreshControl.endRefreshing()
        
        switch state {
        case .loading:
            emptyStateLabel.isHidden = true
            tableView.isHidden = true
        case .content(let sections):
            self.sections = sections
            tableView.reloadData()
            updateEmptyState()
        case .empty:
            sections = []
            tableView.reloadData()
            emptyStateLabel.text = "Транзакций пока нет"
            emptyStateLabel.isHidden = false
            tableView.isHidden = false
        case .error(let message):
            sections = []
            tableView.reloadData()
            emptyStateLabel.text = message
            emptyStateLabel.isHidden = false
            tableView.isHidden = false
        }
    }
}

extension TransactionListViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].cells.count
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: TransactionTableViewCell = tableView.dequeueReusableCell(at: indexPath)
        cell.configure(with: sections[indexPath.section].cells[indexPath.row])
        return cell
    }
}

extension TransactionListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        interactor.selectTransaction(id: sections[indexPath.section].cells[indexPath.row].id)
    }
}
