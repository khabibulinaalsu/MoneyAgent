import UIKit

final class CapitalAddViewController: UIViewController {
    private let interactor: CapitalAddBusinessLogic
    private let formMode: CapitalAssetFormMode
    private let onSave: () -> Void
    
    private var kinds: [CapitalAssetKindOption] = []
    private var currencies: [Currency] = []
    private var propertyOptions: [CapitalLinkedAssetOption] = []
    private var loanOptions: [CapitalLinkedAssetOption] = []
    private var selectedKind: CapitalAssetKindOption = .cash
    private var selectedCurrency: Currency = .rub
    private var selectedLinkedPropertyID: UUID?
    private var selectedLinkedLoanID: UUID?
    private var hasAppliedPrefill = false
    
    private let scrollView = UIScrollView()
    
    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 18
        return stackView
    }()
    
    private let detailsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 18
        return stackView
    }()
    
    private let nameTextField = CapitalAddViewController.makeTextField(
        placeholder: "Название"
    )
    private let balanceTextField = CapitalAddViewController.makeAmountTextField()
    private let initialAmountTextField = CapitalAddViewController.makeAmountTextField()
    private let currentBalanceTextField = CapitalAddViewController.makeAmountTextField()
    private let initialDebtTextField = CapitalAddViewController.makeAmountTextField()
    private let remainingDebtTextField = CapitalAddViewController.makeAmountTextField()
    private let estimatedValueTextField = CapitalAddViewController.makeAmountTextField()
    private let annualInterestRateTextField = CapitalAddViewController.makeAmountTextField(placeholder: "0")
    
    private let bankNameTextField = CapitalAddViewController.makeTextField(placeholder: "Название банка")
    private let accountLastDigitsTextField = CapitalAddViewController.makeTextField(placeholder: "Последние цифры")
    private let lenderNameTextField = CapitalAddViewController.makeTextField(placeholder: "Кредитор")
    private let propertyTypeTextField = CapitalAddViewController.makeTextField(placeholder: "Квартира, машина, техника")
    private let addressTextField = CapitalAddViewController.makeTextField(placeholder: "Адрес")
    private let walletNameTextField = CapitalAddViewController.makeTextField(placeholder: "Название кошелька")
    private let walletAddressTextField = CapitalAddViewController.makeTextField(placeholder: "Адрес кошелька")
    private let networkTextField = CapitalAddViewController.makeTextField(placeholder: "Сеть")
    private let employerNameTextField = CapitalAddViewController.makeTextField(placeholder: "Работодатель")
    private let positionTextField = CapitalAddViewController.makeTextField(placeholder: "Должность")
    private let serviceNameTextField = CapitalAddViewController.makeTextField(placeholder: "Название сервиса")
    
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
    
    private let openedAtDatePicker = CapitalAddViewController.makeDatePicker()
    private let maturityDatePicker = CapitalAddViewController.makeDatePicker()
    private let acquiredAtDatePicker = CapitalAddViewController.makeDatePicker()
    private lazy var openedAtDatePickerContainer = makeLeadingContainer(contentView: openedAtDatePicker)
    private lazy var maturityDatePickerContainer = makeLeadingContainer(contentView: maturityDatePicker)
    private lazy var acquiredAtDatePickerContainer = makeLeadingContainer(contentView: acquiredAtDatePicker)
    
    private let hasMaturityDateSwitch = UISwitch()
    private let hasAcquiredAtSwitch = UISwitch()
    
    private let isLiquidSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.isOn = true
        return toggle
    }()
    
    private let kindButton = CapitalAddViewController.makeSelectionButton()
    private let currencyButton = CapitalAddViewController.makeSelectionButton()
    private let linkedPropertyButton = CapitalAddViewController.makeSelectionButton()
    private let linkedLoanButton = CapitalAddViewController.makeSelectionButton()
    
    private let includeInNetWorthSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.isOn = true
        return toggle
    }()
    
    private let canAddManualTransactionSwitch: UISwitch = {
        let toggle = UISwitch()
        toggle.isOn = true
        return toggle
    }()

    private let stateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    private lazy var saveBarButtonItem = UIBarButtonItem(
        image: .save,
        style: .prominent,
        target: self,
        action: #selector(saveButtonTapped)
    )
    
    init(
        interactor: CapitalAddBusinessLogic,
        formMode: CapitalAssetFormMode,
        onSave: @escaping () -> Void
    ) {
        self.interactor = interactor
        self.formMode = formMode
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
        title = isEditingMode ? "Редактировать ассет" : "Новый ассет"
        view.backgroundColor = .systemBackground
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelButtonTapped)
        )
        navigationItem.rightBarButtonItem = saveBarButtonItem
        
        hasMaturityDateSwitch.addTarget(self, action: #selector(optionalDateSwitchChanged), for: .valueChanged)
        hasAcquiredAtSwitch.addTarget(self, action: #selector(optionalDateSwitchChanged), for: .valueChanged)
        
        view.addSubview(scrollView)
        view.addSubview(stateLabel)
        scrollView.addSubview(contentStackView)
        
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Название", contentView: nameTextField))
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Тип", contentView: kindButton))
        contentStackView.addArrangedSubview(makeFieldContainer(title: "Валюта оценки", contentView: currencyButton))
        contentStackView.addArrangedSubview(detailsStackView)
        contentStackView.addArrangedSubview(makeSwitchRow(title: "Учитывать в капитале", toggle: includeInNetWorthSwitch))
        contentStackView.addArrangedSubview(makeSwitchRow(title: "Ручные транзакции", toggle: canAddManualTransactionSwitch))
        
        noteTextView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        stateLabel.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            noteTextView.heightAnchor.constraint(equalToConstant: 112),
            
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentStackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 20),
            contentStackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            contentStackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),
            
            stateLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stateLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            stateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
        
        kindButton.isEnabled = !isEditingMode
        currencyButton.isEnabled = !isEditingMode
        updateDetailFields()
    }
    
    private static func makeTextField(placeholder: String) -> UITextField {
        let textField = UITextField()
        textField.placeholder = placeholder
        textField.borderStyle = .roundedRect
        textField.returnKeyType = .next
        return textField
    }
    
    private static func makeAmountTextField(placeholder: String = "0") -> UITextField {
        let textField = makeTextField(placeholder: placeholder)
        textField.keyboardType = .numbersAndPunctuation
        return textField
    }
    
    private static func makeDatePicker() -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        picker.locale = Locale(identifier: "ru_RU")
        picker.preferredDatePickerStyle = .compact
        picker.contentHorizontalAlignment = .leading
        picker.setContentHuggingPriority(.required, for: .horizontal)
        picker.setContentCompressionResistancePriority(.required, for: .horizontal)
        return picker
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
    
    private func makeSwitchRow(title: String, toggle: UISwitch) -> UIView {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        
        let stackView = UIStackView(arrangedSubviews: [label, toggle])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.alignment = .center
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
        button.showsMenuAsPrimaryAction = true
        return button
    }

    private var isEditingMode: Bool {
        if case .edit = formMode {
            return true
        }
        return false
    }
    
    @objc private func cancelButtonTapped() {
        dismiss(animated: true)
    }
    
    @objc private func saveButtonTapped() {
        view.endEditing(true)
        
        guard let request = makeSaveRequest() else {
            showAlert(message: "Заполните обязательные поля и корректные суммы")
            return
        }
        
        interactor.saveAsset(request)
    }
    
    @objc private func optionalDateSwitchChanged() {
        updateOptionalDatePickers()
    }
    
    private func makeSaveRequest() -> CapitalAddSaveRequest? {
        let name = (nameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let details = makeDetailsDraft() else {
            return nil
        }
        
        return CapitalAddSaveRequest(
            name: name,
            kind: selectedKind,
            currency: selectedCurrency,
            details: details,
            includeInNetWorth: includeInNetWorthSwitch.isOn,
            canAddManualTransaction: canAddManualTransactionSwitch.isOn
        )
    }
    
    private func makeDetailsDraft() -> CapitalAssetDetailsDraft? {
        switch selectedKind {
        case .cash:
            guard let balance = parseAmount(from: balanceTextField.text) else {
                return nil
            }
            return .cash(balance: balance)
        case .bankAccount:
            guard
                let balance = parseAmount(from: balanceTextField.text),
                let bankName = requiredText(from: bankNameTextField)
            else {
                return nil
            }
            return .bankAccount(
                balance: balance,
                bankName: bankName,
                accountNumberLastDigits: optionalText(from: accountLastDigitsTextField)
            )
        case .deposit:
            guard
                let initialAmount = parsePositiveAmount(from: initialAmountTextField.text),
                let currentBalance = parseAmount(from: currentBalanceTextField.text),
                let annualInterestRate = parseNonNegativeAmount(from: annualInterestRateTextField.text)
            else {
                return nil
            }
            return .deposit(
                initialAmount: initialAmount,
                currentBalance: currentBalance,
                bankName: optionalText(from: bankNameTextField),
                openedAt: openedAtDatePicker.date,
                maturityDate: hasMaturityDateSwitch.isOn ? maturityDatePicker.date : nil,
                annualInterestRate: annualInterestRate,
                isLiquid: isLiquidSwitch.isOn
            )
        case .loan:
            guard
                let initialDebt = parsePositiveAmount(from: initialDebtTextField.text),
                let remainingDebt = parseNonNegativeAmount(from: remainingDebtTextField.text),
                let annualInterestRate = parseNonNegativeAmount(from: annualInterestRateTextField.text)
            else {
                return nil
            }
            return .loan(
                initialDebt: initialDebt,
                remainingDebt: remainingDebt,
                lenderName: optionalText(from: lenderNameTextField),
                annualInterestRate: annualInterestRate,
                linkedPropertyID: selectedLinkedPropertyID
            )
        case .property:
            guard
                let estimatedValue = parseAmount(from: estimatedValueTextField.text),
                let propertyType = requiredText(from: propertyTypeTextField)
            else {
                return nil
            }
            return .property(
                estimatedValue: estimatedValue,
                propertyType: propertyType,
                address: optionalText(from: addressTextField),
                acquiredAt: hasAcquiredAtSwitch.isOn ? acquiredAtDatePicker.date : nil,
                linkedLoanID: selectedLinkedLoanID
            )
        case .cryptoWallet:
            guard let estimatedValue = parseAmount(from: estimatedValueTextField.text) else {
                return nil
            }
            return .cryptoWallet(
                estimatedValue: estimatedValue,
                walletName: optionalText(from: walletNameTextField),
                walletAddress: optionalText(from: walletAddressTextField),
                network: optionalText(from: networkTextField)
            )
        case .job:
            guard let employerName = requiredText(from: employerNameTextField) else {
                return nil
            }
            return .job(
                employerName: employerName,
                position: optionalText(from: positionTextField)
            )
        case .subscription:
            guard let serviceName = requiredText(from: serviceNameTextField) else {
                return nil
            }
            return .subscription(serviceName: serviceName)
        case .custom:
            guard let estimatedValue = parseAmount(from: estimatedValueTextField.text) else {
                return nil
            }
            return .custom(
                estimatedValue: estimatedValue,
                note: noteTextView.text.trimmingCharacters(in: .whitespacesAndNewlines),
                isLiquid: isLiquidSwitch.isOn
            )
        }
    }
    
    private func parsePositiveAmount(from text: String?) -> Decimal? {
        guard let amount = parseAmount(from: text), amount > 0 else {
            return nil
        }
        
        return amount
    }
    
    private func parseNonNegativeAmount(from text: String?) -> Decimal? {
        guard let amount = parseAmount(from: text), amount >= 0 else {
            return nil
        }
        
        return amount
    }
    
    private func parseAmount(from text: String?) -> Decimal? {
        let normalizedText = (text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        
        return Decimal(string: normalizedText, locale: Locale(identifier: "en_US_POSIX"))
    }
    
    private func requiredText(from textField: UITextField) -> String? {
        let text = optionalText(from: textField)
        return text?.isEmpty == false ? text : nil
    }
    
    private func optionalText(from textField: UITextField) -> String? {
        let text = (textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
    
    private func apply(data: CapitalAddData) {
        kinds = data.kinds
        currencies = data.currencies
        propertyOptions = data.propertyOptions
        loanOptions = data.loanOptions

        if !hasAppliedPrefill, let prefill = data.prefill {
            apply(prefill: prefill)
            hasAppliedPrefill = true
        }
        
        if !kinds.contains(selectedKind) {
            selectedKind = kinds.first ?? .cash
        }
        
        if !currencies.contains(selectedCurrency) {
            selectedCurrency = currencies.first ?? .rub
        }
        
        if selectedLinkedPropertyID.map({ id in !propertyOptions.contains(where: { $0.id == id }) }) == true {
            selectedLinkedPropertyID = nil
        }
        
        if selectedLinkedLoanID.map({ id in !loanOptions.contains(where: { $0.id == id }) }) == true {
            selectedLinkedLoanID = nil
        }
        
        updateMenus()
        updateDetailFields()
    }
    
    private func updateMenus() {
        ensureSelectedCurrencyIsAvailable()
        
        kindButton.menu = UIMenu(children: kinds.map { kind in
            UIAction(
                title: kind.title,
                image: UIImage(systemName: kind.iconName),
                state: kind == selectedKind ? .on : .off
            ) { [weak self] _ in
                self?.selectedKind = kind
                self?.updateMenus()
                self?.updateDetailFields()
            }
        })
        
        currencyButton.menu = UIMenu(children: availableCurrencies.map { currency in
            UIAction(
                title: "\(currency.rawValue) · \(currency.symbol)",
                state: currency == selectedCurrency ? .on : .off
            ) { [weak self] _ in
                self?.selectedCurrency = currency
                self?.updateMenus()
            }
        })
        
        setButtonTitle(kindButton, title: selectedKind.title)
        setButtonTitle(currencyButton, title: "\(selectedCurrency.rawValue) · \(selectedCurrency.symbol)")
        updateLinkedAssetMenus()
    }
    
    private var availableCurrencies: [Currency] {
        let filteredCurrencies = selectedKind == .cryptoWallet
            ? currencies.filter(\.isCrypto)
            : currencies
        return filteredCurrencies.isEmpty ? currencies : filteredCurrencies
    }
    
    private func ensureSelectedCurrencyIsAvailable() {
        let currencies = availableCurrencies
        guard !currencies.contains(selectedCurrency) else { return }
        selectedCurrency = currencies.first ?? .rub
    }
    
    private func updateLinkedAssetMenus() {
        linkedPropertyButton.menu = makeLinkedAssetMenu(
            options: propertyOptions,
            selectedID: selectedLinkedPropertyID
        ) { [weak self] id in
            self?.selectedLinkedPropertyID = id
            self?.updateLinkedAssetMenus()
        }
        
        linkedLoanButton.menu = makeLinkedAssetMenu(
            options: loanOptions,
            selectedID: selectedLinkedLoanID
        ) { [weak self] id in
            self?.selectedLinkedLoanID = id
            self?.updateLinkedAssetMenus()
        }
        
        setButtonTitle(
            linkedPropertyButton,
            title: propertyOptions.first(where: { $0.id == selectedLinkedPropertyID })?.title ?? "Не выбрано"
        )
        setButtonTitle(
            linkedLoanButton,
            title: loanOptions.first(where: { $0.id == selectedLinkedLoanID })?.title ?? "Не выбрано"
        )
    }
    
    private func makeLinkedAssetMenu(
        options: [CapitalLinkedAssetOption],
        selectedID: UUID?,
        handler: @escaping (UUID?) -> Void
    ) -> UIMenu {
        let emptyAction = UIAction(
            title: "Не выбрано",
            state: selectedID == nil ? .on : .off
        ) { _ in
            handler(nil)
        }
        
        let actions = options.map { option in
            UIAction(
                title: option.title,
                state: option.id == selectedID ? .on : .off
            ) { _ in
                handler(option.id)
            }
        }
        
        return UIMenu(children: [emptyAction] + actions)
    }
    
    private func updateDetailFields() {
        detailsStackView.arrangedSubviews.forEach { view in
            detailsStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        
        switch selectedKind {
        case .cash:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Баланс", contentView: balanceTextField))
        case .bankAccount:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Баланс", contentView: balanceTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Банк", contentView: bankNameTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Последние цифры счета", contentView: accountLastDigitsTextField))
        case .deposit:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Начальная сумма", contentView: initialAmountTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Текущий баланс", contentView: currentBalanceTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Банк", contentView: bankNameTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Дата открытия", contentView: openedAtDatePickerContainer))
            detailsStackView.addArrangedSubview(makeSwitchRow(title: "Есть дата закрытия", toggle: hasMaturityDateSwitch))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Дата закрытия", contentView: maturityDatePickerContainer))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Годовая ставка, %", contentView: annualInterestRateTextField))
            detailsStackView.addArrangedSubview(makeSwitchRow(title: "Является платежным средством", toggle: isLiquidSwitch))
        case .loan:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Начальный долг", contentView: initialDebtTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Остаток долга", contentView: remainingDebtTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Кредитор", contentView: lenderNameTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Годовая ставка, %", contentView: annualInterestRateTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Связанное имущество", contentView: linkedPropertyButton))
        case .property:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Оценочная стоимость", contentView: estimatedValueTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Тип имущества", contentView: propertyTypeTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Адрес", contentView: addressTextField))
            detailsStackView.addArrangedSubview(makeSwitchRow(title: "Есть дата покупки", toggle: hasAcquiredAtSwitch))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Дата покупки", contentView: acquiredAtDatePickerContainer))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Связанный кредит", contentView: linkedLoanButton))
        case .cryptoWallet:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Оценочная стоимость", contentView: estimatedValueTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Название кошелька", contentView: walletNameTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Адрес кошелька", contentView: walletAddressTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Сеть", contentView: networkTextField))
        case .job:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Работодатель", contentView: employerNameTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Должность", contentView: positionTextField))
        case .subscription:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Сервис", contentView: serviceNameTextField))
        case .custom:
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Оценочная стоимость", contentView: estimatedValueTextField))
            detailsStackView.addArrangedSubview(makeFieldContainer(title: "Заметка", contentView: noteTextView))
            detailsStackView.addArrangedSubview(makeSwitchRow(title: "Является платежным средством", toggle: isLiquidSwitch))
        }
        
        updateOptionalDatePickers()
    }
    
    private func updateOptionalDatePickers() {
        maturityDatePicker.isEnabled = hasMaturityDateSwitch.isOn
        maturityDatePicker.alpha = hasMaturityDateSwitch.isOn ? 1 : 0.4
        acquiredAtDatePicker.isEnabled = hasAcquiredAtSwitch.isOn
        acquiredAtDatePicker.alpha = hasAcquiredAtSwitch.isOn ? 1 : 0.4
    }
    
    private func setButtonTitle(_ button: UIButton, title: String) {
        var configuration = button.configuration ?? UIButton.Configuration.gray()
        configuration.title = title
        button.configuration = configuration
    }
    
    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }

    private func apply(prefill: CapitalAddPrefill) {
        nameTextField.text = prefill.name
        selectedKind = prefill.kind
        selectedCurrency = prefill.currency
        includeInNetWorthSwitch.isOn = prefill.includeInNetWorth
        canAddManualTransactionSwitch.isOn = prefill.canAddManualTransaction
        fillDetails(prefill.details)
    }

    private func fillDetails(_ details: CapitalAssetDetailsDraft) {
        switch details {
        case .cash(let balance):
            balanceTextField.text = amountText(for: balance)
        case .bankAccount(let balance, let bankName, let accountNumberLastDigits):
            balanceTextField.text = amountText(for: balance)
            bankNameTextField.text = bankName
            accountLastDigitsTextField.text = accountNumberLastDigits
        case .deposit(let initialAmount, let currentBalance, let bankName, let openedAt, let maturityDate, let annualInterestRate, let isLiquid):
            initialAmountTextField.text = amountText(for: initialAmount)
            currentBalanceTextField.text = amountText(for: currentBalance)
            bankNameTextField.text = bankName
            openedAtDatePicker.date = openedAt
            hasMaturityDateSwitch.isOn = maturityDate != nil
            maturityDatePicker.date = maturityDate ?? openedAt
            annualInterestRateTextField.text = amountText(for: annualInterestRate)
            isLiquidSwitch.isOn = isLiquid
        case .loan(let initialDebt, let remainingDebt, let lenderName, let annualInterestRate, let linkedPropertyID):
            initialDebtTextField.text = amountText(for: initialDebt)
            remainingDebtTextField.text = amountText(for: remainingDebt)
            lenderNameTextField.text = lenderName
            annualInterestRateTextField.text = amountText(for: annualInterestRate)
            selectedLinkedPropertyID = linkedPropertyID
        case .property(let estimatedValue, let propertyType, let address, let acquiredAt, let linkedLoanID):
            estimatedValueTextField.text = amountText(for: estimatedValue)
            propertyTypeTextField.text = propertyType
            addressTextField.text = address
            hasAcquiredAtSwitch.isOn = acquiredAt != nil
            acquiredAtDatePicker.date = acquiredAt ?? Date()
            selectedLinkedLoanID = linkedLoanID
        case .cryptoWallet(let estimatedValue, let walletName, let walletAddress, let network):
            estimatedValueTextField.text = amountText(for: estimatedValue)
            walletNameTextField.text = walletName
            walletAddressTextField.text = walletAddress
            networkTextField.text = network
        case .job(let employerName, let position):
            employerNameTextField.text = employerName
            positionTextField.text = position
        case .subscription(let serviceName):
            serviceNameTextField.text = serviceName
        case .custom(let estimatedValue, let note, let isLiquid):
            estimatedValueTextField.text = amountText(for: estimatedValue)
            noteTextView.text = note
            isLiquidSwitch.isOn = isLiquid
        }
    }
    private func amountText(for value: Decimal) -> String {
        NSDecimalNumber(decimal: value).stringValue
    }
}

extension CapitalAddViewController: CapitalAddDisplayLogic {
    func display(state: CapitalAddViewState) {
        switch state {
        case .loading:
            stateLabel.text = "Загрузка..."
            stateLabel.isHidden = false
            scrollView.isHidden = true
            saveBarButtonItem.isEnabled = false
        case .content(let data):
            stateLabel.isHidden = true
            scrollView.isHidden = false
            saveBarButtonItem.isEnabled = true
            apply(data: data)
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
