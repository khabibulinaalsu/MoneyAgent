import UIKit

final class CategoryPickerViewController: UIViewController {
    var onSelect: ((UUID) -> Void)?
    var onAdd: (() -> Void)?
    var onEdit: ((TransactionAddCategoryOption) -> Void)?
    var onDelete: ((TransactionAddCategoryOption) -> Void)?
    
    private var categories: [TransactionAddCategoryOption]
    private var selectedCategoryID: UUID?
    
    private let tableView = UITableView()
    
    init(categories: [TransactionAddCategoryOption], selectedCategoryID: UUID?) {
        self.categories = categories
        self.selectedCategoryID = selectedCategoryID
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    func update(categories: [TransactionAddCategoryOption], selectedCategoryID: UUID?) {
        self.categories = categories
        self.selectedCategoryID = selectedCategoryID
        tableView.reloadData()
    }
    
    private func setupUI() {
        title = "Категория"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addButtonTapped)
        )
        
        tableView.dataSource = self
        tableView.delegate = self
        
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    @objc private func addButtonTapped() {
        onAdd?()
    }
}

extension CategoryPickerViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        categories.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let identifier = "CategoryCell"
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier)
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: identifier)
        let category = categories[indexPath.row]
        let color = UIColor(hex: category.colorHEX) ?? .systemGray
        
        cell.textLabel?.text = category.name
        cell.imageView?.image = UIImage(systemName: category.iconName)
        cell.imageView?.tintColor = color
        cell.accessoryType = category.id == selectedCategoryID ? .checkmark : .none
        return cell
    }
}

extension CategoryPickerViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let category = categories[indexPath.row]
        selectedCategoryID = category.id
        onSelect?(category.id)
        navigationController?.popViewController(animated: true)
    }
    
    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let category = categories[indexPath.row]
        let editAction = UIContextualAction(style: .normal, title: nil) { [weak self] _, _, completion in
            self?.onEdit?(category)
            completion(true)
        }
        editAction.image = .edit
        editAction.backgroundColor = .systemBlue
        
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            self?.onDelete?(category)
            completion(true)
        }
        deleteAction.image = .trash
        
        return UISwipeActionsConfiguration(actions: [deleteAction, editAction])
    }
}
