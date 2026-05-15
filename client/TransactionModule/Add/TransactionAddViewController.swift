import UIKit

final class TransactionAddViewController: UIViewController {
    private let interactor: TransactionAddBusinessLogic
    private let onSave: () -> Void
    
    private var assets: [TransactionAddAssetOption] = []
    private var categories: [TransactionAddCategoryOption] = []
    private var selectedSourceAssetID: UUID?
    private var selectedDestinationAssetID: UUID?
    private var selectedCategoryID: UUID?
    private weak var categoryPickerViewController: CategoryPickerViewController?
    
    private let scrollView = UIScrollView()
    
    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 18
        return stackView
    }()
    
    private let titleTextField: UITextField = {
        let textField = UITextField()
        textField.placeholder = "Название"
        textField.borderStyle = .roundedRect
        textField.returnKeyType = .next
        return textField
    }()
    
    private let amountTextField: UITextField = {
        let textField = UITextField()
        textField.placeholder = "0"
        textField.borderStyle = .roundedRect
        textField.keyboardType = .decimalPad
        return textField
    }()
    
    private let destinationAmountTextField: UITextField = {
        let textField = UITextField()
        textField.placeholder = "0"
        textField.borderStyle = .roundedRect
        textField.keyboardType = .decimalPad
        return textField
    }()
    
    private let typeSegmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["Расход", "Доход", "Трансфер"])
        control.selectedSegmentIndex = TransactionAddMode.expense.rawValue
        return control
    }()
    
    private let sourceAssetButton = TransactionAddViewController.makeSelectionButton()
    private let destinationAssetButton = TransactionAddViewController.makeSelectionButton()
    private let categoryButton = TransactionAddViewController.makeSelectionButton()
    private weak var sourceAssetTitleLabel: UILabel?
    private var destinationAmountContainer: UIView?
    private var destinationAssetContainer: UIView?
    
    private let datePicker: UIDatePicker = {
        let picker = UIDatePicker()
        picker.datePickerMode = .dateAndTime
        picker.locale = Locale(identifier: "ru_RU")
        picker.preferredDatePickerStyle = .compact
        picker.contentHorizontalAlignment = .leading
        picker.setContentHuggingPriority(.required, for: .horizontal)
        picker.setContentCompressionResistancePriority(.required, for: .horizontal)
        return picker
    }()
    
    private let noteTextView: UITextView = {
        let textView = UITextView()
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.layer.borderWidth = 1
        textView.layer.borderColor = UIColor.separator.cgColor
        textView.layer.cornerRadius = 8
        textView.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        return textView
    }()
    
    private let stateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var saveBarButtonItem = UIBarButtonItem(
        image: .save,
        style: .prominent,
        target: self,
        action: #selector(saveButtonTapped)
    )
    
    private lazy var scanBarButtonItem = UIBarButtonItem(
        image: .codeScanner,
        style: .plain,
        target: self,
        action: #selector(scanButtonTapped)
    )
    
    init(
        interactor: TransactionAddBusinessLogic,
        onSave: @escaping () -> Void
    ) {
        self.interactor = interactor
        self.onSave = onSave
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        enableKeyboardDismissOnTap()
        interactor.viewDidLoad()
    }
    
    private func setupUI() {
        title = "Транзакция"
        view.backgroundColor = .systemBackground
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelButtonTapped)
        )
        saveBarButtonItem.isEnabled = false
        scanBarButtonItem.accessibilityLabel = "Добавить код"
        navigationItem.rightBarButtonItems = [saveBarButtonItem, scanBarButtonItem]
        
        titleTextField.addTarget(self, action: #selector(titleDidChange), for: .editingChanged)
        typeSegmentedControl.addTarget(self, action: #selector(typeDidChange), for: .valueChanged)
        categoryButton.addTarget(self, action: #selector(categoryButtonTapped), for: .touchUpInside)
        
        view.addSubview(scrollView)
        view.addSubview(stateLabel)
        scrollView.addSubview(contentStackView)
        
        let sourceContainer = makeFieldContainer(title: "Откуда", contentView: sourceAssetButton)
        let destinationContainer = makeFieldContainer(title: "Куда", contentView: destinationAssetButton)
        let destinationAmountContainer = makeFieldContainer(title: "Сумма получения", contentView: destinationAmountTextField)
        let datePickerContainer = makeLeadingContainer(contentView: datePicker)
        
        self.sourceAssetTitleLabel = (sourceContainer as? UIStackView)?.arrangedSubviews.first as? UILabel
        self.destinationAmountContainer = destinationAmountContainer
        self.destinationAssetContainer = destinationContainer
        
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Название", contentView: titleTextField))
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Сумма", contentView: amountTextField))
        contentStackView.addArrangedSubview(destinationAmountContainer)
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Тип", contentView: typeSegmentedControl))
        contentStackView.addArrangedSubview(sourceContainer)
        contentStackView.addArrangedSubview(destinationContainer)
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Категория", contentView: categoryButton))
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Дата и время", contentView: datePickerContainer))
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Комментарий", contentView: noteTextView))
        
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        stateLabel.translatesAutoresizingMaskIntoConstraints = false
        noteTextView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentStackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 20),
            contentStackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
            
            noteTextView.heightAnchor.constraint(equalToConstant: 112),
            
            stateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            stateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
        
        updateModeVisibility()
    }
    
    private func makeFieldContainer(title: String, contentView: UIView) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        
        let stackView = UIStackView(arrangedSubviews: [label, contentView])
        stackView.axis = .vertical
        stackView.spacing = 8
        return stackView
    }
    
    private func makeLeadingContainer(contentView: UIView) -> UIView {
        let container = UIView()
        container.addSubview(contentView)
        contentView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: container.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            contentView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            contentView.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor)
        ])
        
        return container
    }
    
    private static func makeSelectionButton() -> UIButton {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.gray()
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12)
        configuration.image = .chevronDown
        configuration.imagePlacement = .trailing
        configuration.imagePadding = 8
        button.configuration = configuration
        button.contentHorizontalAlignment = .fill
        return button
    }
    
    @objc private func cancelButtonTapped() {
        dismiss(animated: true)
    }
    
    @objc private func scanButtonTapped() {
        view.endEditing(true)
        interactor.scanCode()
    }
    
    @objc private func titleDidChange() {
        interactor.titleDidChange(titleTextField.text ?? "")
    }
    
    @objc private func typeDidChange() {
        updateModeVisibility()
        updateAssetButtons()
    }
    
    @objc private func categoryButtonTapped() {
        let picker = CategoryPickerViewController(
            categories: categories,
            selectedCategoryID: selectedCategoryID
        )
        picker.onSelect = { [weak self] id in
            self?.selectedCategoryID = id
            self?.updateCategoryButton()
        }
        picker.onAdd = { [weak self] in
            self?.showCategoryEditor(category: nil)
        }
        picker.onEdit = { [weak self] category in
            self?.showCategoryEditor(category: CategoryEditorModel(category: category))
        }
        picker.onDelete = { [weak self] category in
            self?.deleteCategory(category)
        }
        
        categoryPickerViewController = picker
        navigationController?.pushViewController(picker, animated: true)
    }
    
    @objc private func saveButtonTapped() {
        view.endEditing(true)
        
        guard let request = makeSaveRequest() else {
            showAlert(message: "Заполните название, сумму, ассеты и категорию")
            return
        }
        
        if request.mode == .transfer, request.sourceAssetID == request.destinationAssetID {
            showAlert(message: "Для трансфера выберите разные ассеты")
            return
        }
        
        interactor.saveTransaction(request)
    }
    
    private func showCategoryEditor(category: CategoryEditorModel?) {
        let editor = CategoryEditorViewController(category: category)
        editor.onSave = { [weak self] draft in
            if let id = category?.id {
                self?.interactor.updateCategory(id: id, draft: draft)
            } else {
                self?.interactor.createCategory(draft)
            }
        }
        navigationController?.pushViewController(editor, animated: true)
    }
    
    private func deleteCategory(_ category: TransactionAddCategoryOption) {
        let alert = UIAlertController(
            title: "Удалить категорию?",
            message: category.name,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Удалить", style: .destructive) { [weak self] _ in
            if self?.selectedCategoryID == category.id {
                self?.selectedCategoryID = nil
            }
            self?.interactor.deleteCategory(id: category.id)
        })
        navigationController?.topViewController?.present(alert, animated: true)
    }
    
    private func makeSaveRequest() -> TransactionAddSaveRequest? {
        let title = (titleTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let note = noteTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = parseAmount(from: amountTextField.text)
        let destinationAmount = selectedMode == .transfer
            ? parseAmount(from: destinationAmountTextField.text)
            : nil
        
        guard
            !title.isEmpty,
            let amount,
            amount > 0,
            let sourceAssetID = selectedSourceAssetID,
            let categoryID = selectedCategoryID
        else {
            return nil
        }
        
        if selectedMode == .transfer {
            guard let destinationAmount, destinationAmount > 0, selectedDestinationAssetID != nil else {
                return nil
            }
        }
        
        return TransactionAddSaveRequest(
            title: title,
            amount: amount,
            destinationAmount: destinationAmount,
            mode: selectedMode,
            sourceAssetID: sourceAssetID,
            destinationAssetID: selectedMode == .transfer ? selectedDestinationAssetID : nil,
            categoryID: categoryID,
            date: datePicker.date,
            note: note
        )
    }
    
    private func parseAmount(from text: String?) -> Decimal? {
        let normalizedText = (text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        
        return Decimal(string: normalizedText, locale: Locale(identifier: "en_US_POSIX"))
    }
    
    private var selectedMode: TransactionAddMode {
        TransactionAddMode(rawValue: typeSegmentedControl.selectedSegmentIndex) ?? .expense
    }
    
    private func apply(data: TransactionAddData) {
        title = data.navigationTitle
        assets = data.assets
        categories = data.categories
        
        if selectedSourceAssetID == nil || !assets.contains(where: { $0.id == selectedSourceAssetID }) {
            selectedSourceAssetID = assets.first?.id
        }
        
        if selectedDestinationAssetID == nil || !assets.contains(where: { $0.id == selectedDestinationAssetID }) {
            selectedDestinationAssetID = assets.first(where: { $0.id != selectedSourceAssetID })?.id ?? assets.first?.id
        }
        
        if selectedCategoryID == nil || !categories.contains(where: { $0.id == selectedCategoryID }) {
            selectedCategoryID = categories.first?.id
        }
        
        categoryPickerViewController?.update(
            categories: categories,
            selectedCategoryID: selectedCategoryID
        )
        updateAssetButtons()
        updateCategoryButton()
        saveBarButtonItem.isEnabled = !assets.isEmpty && !categories.isEmpty
    }
    
    private func apply(form: TransactionAddFormModel?) {
        guard let form else {
            return
        }
        
        titleTextField.text = form.title
        amountTextField.text = form.amountText
        destinationAmountTextField.text = form.destinationAmountText
        noteTextView.text = form.note
        datePicker.date = form.date
        selectedSourceAssetID = form.sourceAssetID
        selectedDestinationAssetID = form.destinationAssetID
        selectedCategoryID = form.categoryID
        typeSegmentedControl.selectedSegmentIndex = form.mode.rawValue
        updateModeVisibility()
    }
    
    private func updateModeVisibility() {
        sourceAssetTitleLabel?.text = selectedMode == .income ? "Куда" : "Откуда"
        destinationAmountContainer?.isHidden = selectedMode != .transfer
        destinationAssetContainer?.isHidden = selectedMode != .transfer
    }
    
    private func updateAssetButtons() {
        sourceAssetButton.showsMenuAsPrimaryAction = true
        destinationAssetButton.showsMenuAsPrimaryAction = true
        
        sourceAssetButton.menu = makeAssetMenu(selectedID: selectedSourceAssetID) { [weak self] asset in
            self?.selectedSourceAssetID = asset.id
            if self?.selectedDestinationAssetID == asset.id {
                self?.selectedDestinationAssetID = self?.assets.first(where: { $0.id != asset.id })?.id
            }
            self?.updateAssetButtons()
        }
        
        destinationAssetButton.menu = makeAssetMenu(selectedID: selectedDestinationAssetID) { [weak self] asset in
            self?.selectedDestinationAssetID = asset.id
            self?.updateAssetButtons()
        }
        
        setButtonTitle(
            sourceAssetButton,
            title: assets.first(where: { $0.id == selectedSourceAssetID })?.title ?? "Выберите ассет"
        )
        setButtonTitle(
            destinationAssetButton,
            title: assets.first(where: { $0.id == selectedDestinationAssetID })?.title ?? "Выберите ассет"
        )
    }
    
    private func makeAssetMenu(
        selectedID: UUID?,
        handler: @escaping (TransactionAddAssetOption) -> Void
    ) -> UIMenu {
        UIMenu(children: assets.map { asset in
            UIAction(
                title: asset.menuTitle,
                state: asset.id == selectedID ? .on : .off
            ) { _ in
                handler(asset)
            }
        })
    }
    
    private func updateCategoryButton() {
        setButtonTitle(
            categoryButton,
            title: categories.first(where: { $0.id == selectedCategoryID })?.name ?? "Выберите категорию"
        )
    }
    
    private func setButtonTitle(_ button: UIButton, title: String) {
        var configuration = button.configuration ?? UIButton.Configuration.gray()
        configuration.title = title
        button.configuration = configuration
    }
    
    private func apply(scannedCode: TransactionAddScannedCodeModel) {
        if let titleText = scannedCode.titleText,
           (titleTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            titleTextField.text = titleText
        }
        
        if let amountText = scannedCode.amountText {
            amountTextField.text = amountText
        }
        
        if let mode = scannedCode.mode {
            typeSegmentedControl.selectedSegmentIndex = mode.rawValue
        }
        
        if let sourceAssetID = scannedCode.sourceAssetID {
            selectedSourceAssetID = sourceAssetID
        }
        
        if let categoryID = scannedCode.categoryID {
            selectedCategoryID = categoryID
        }
        
        if let date = scannedCode.date {
            datePicker.date = date
        }
        
        let currentNote = noteTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        noteTextView.text = currentNote.isEmpty
            ? scannedCode.noteText
            : "\(currentNote)\n\(scannedCode.noteText)"
        
        updateModeVisibility()
        updateAssetButtons()
        updateCategoryButton()
    }
    
    private func apply(autocomplete: TransactionAddAutocompleteModel) {
        amountTextField.text = autocomplete.amountText
        destinationAmountTextField.text = autocomplete.destinationAmountText
        selectedSourceAssetID = autocomplete.sourceAssetID
        selectedDestinationAssetID = autocomplete.destinationAssetID
        selectedCategoryID = autocomplete.categoryID
        typeSegmentedControl.selectedSegmentIndex = autocomplete.mode.rawValue
        
        if noteTextView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            noteTextView.text = autocomplete.note
        }
        
        updateModeVisibility()
        updateAssetButtons()
        updateCategoryButton()
    }
    
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }
}

extension TransactionAddViewController: TransactionAddDisplayLogic {
    func display(state: TransactionAddViewState) {
        switch state {
        case .loading:
            stateLabel.text = "Загрузка..."
            stateLabel.isHidden = false
            scrollView.isHidden = true
            saveBarButtonItem.isEnabled = false
        case .content(let data):
            stateLabel.isHidden = true
            scrollView.isHidden = false
            apply(form: data.form)
            apply(data: data)
            if data.assets.isEmpty {
                stateLabel.text = "Нет ликвидных ассетов"
                stateLabel.isHidden = false
            } else if data.categories.isEmpty {
                stateLabel.text = "Добавьте категорию"
                stateLabel.isHidden = false
            }
        case .scannedCode(let scannedCode):
            apply(scannedCode: scannedCode)
        case .autocomplete(let autocomplete):
            apply(autocomplete: autocomplete)
        case .saved:
            onSave()
            dismiss(animated: true)
        case .error(let message):
            scrollView.isHidden = false
            stateLabel.isHidden = true
            showAlert(message: message)
        }
    }
}
