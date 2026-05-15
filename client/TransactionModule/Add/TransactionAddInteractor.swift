import Foundation

protocol TransactionAddBusinessLogic: AnyObject {
    func viewDidLoad()
    func scanCode()
    func handleScannedCode(_ code: String)
    func titleDidChange(_ title: String)
    func saveTransaction(_ request: TransactionAddSaveRequest)
    func createCategory(_ draft: CategoryDraft)
    func updateCategory(id: UUID, draft: CategoryDraft)
    func deleteCategory(id: UUID)
}

final class TransactionAddInteractor: TransactionAddBusinessLogic {
    private let dataManager: DataManager
    private let presenter: TransactionAddPresentationLogic
    private let autocompleteService: TransactionAutocompleting
    private let qrCodeService: TransactionQRCodeParsing
    private let editingTransactionID: UUID?
    
    private var assets: [Asset] = []
    private var categories: [Category] = []
    private var transactions: [Transaction] = []
    private var editingTransaction: Transaction?
    
    init(
        dataManager: DataManager,
        presenter: TransactionAddPresentationLogic,
        autocompleteService: TransactionAutocompleting = TransactionAutocompleteService(),
        qrCodeService: TransactionQRCodeParsing = TransactionQRCodeService(),
        editingTransactionID: UUID? = nil
    ) {
        self.dataManager = dataManager
        self.presenter = presenter
        self.autocompleteService = autocompleteService
        self.qrCodeService = qrCodeService
        self.editingTransactionID = editingTransactionID
    }
    
    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            await loadData()
        }
    }
    
    func scanCode() {
        presenter.presentCodeScanner { [weak self] code in
            self?.handleScannedCode(code)
        }
    }
    
    func handleScannedCode(_ code: String) {
        let scannedCode = qrCodeService.makeScannedCodeModel(
            from: code,
            transactions: transactions,
            assets: assets,
            categories: categories
        )
        presenter.present(scannedCode: scannedCode)
    }
    
    func titleDidChange(_ title: String) {
        guard editingTransactionID == nil else {
            return
        }
        
        guard let autocomplete = autocompleteService.autocomplete(
            titleQuery: title,
            transactions: transactions,
            assets: assets,
            categories: categories
        ) else {
            return
        }
        
        presenter.present(autocomplete: autocomplete)
    }
    
    func saveTransaction(_ request: TransactionAddSaveRequest) {
        Task {
            do {
                let transaction = try makeTransaction(from: request)
                if editingTransactionID == nil {
                    try await dataManager.createTransaction(transaction)
                } else {
                    try await dataManager.updateTransaction(transaction)
                }
                presenter.presentSaved()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    func createCategory(_ draft: CategoryDraft) {
        Task {
            do {
                let category = Category(
                    id: UUID(),
                    name: draft.name,
                    iconName: draft.iconName,
                    colorHEX: draft.colorHEX
                )
                try await dataManager.createCategory(category)
                await loadData()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    func updateCategory(id: UUID, draft: CategoryDraft) {
        Task {
            do {
                let category = Category(
                    id: id,
                    name: draft.name,
                    iconName: draft.iconName,
                    colorHEX: draft.colorHEX
                )
                try await dataManager.updateCategory(category)
                await loadData()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    func deleteCategory(id: UUID) {
        Task {
            do {
                try await dataManager.deleteCategory(id: id)
                await loadData()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    private func loadData() async {
        do {
            assets = try await dataManager.fetchAssets()
                .filter { $0.isActive && $0.isLiquid }
            categories = try await dataManager.fetchCategories()
            transactions = try await dataManager.fetchTransactions()
            editingTransaction = try await loadEditingTransactionIfNeeded()
            
            presenter.present(data: TransactionAddData(
                assets: assets.map(TransactionAddAssetOption.init),
                categories: categories.map(TransactionAddCategoryOption.init),
                form: editingTransaction.map { makeFormModel(from: $0) },
                navigationTitle: editingTransactionID == nil ? "Новая транзакция" : "Редактирование"
            ))
        } catch {
            presenter.present(error: error)
        }
    }
    
    private func loadEditingTransactionIfNeeded() async throws -> Transaction? {
        guard let editingTransactionID else {
            return nil
        }
        
        guard let transaction = try await dataManager.transaction(id: editingTransactionID) else {
            throw DataManagerError.notFound
        }
        
        return transaction
    }
    
    private func makeTransaction(from request: TransactionAddSaveRequest) throws -> Transaction {
        guard let sourceAsset = assets.first(where: { $0.id == request.sourceAssetID }) else {
            throw DataManagerError.notFound
        }
        
        guard categories.contains(where: { $0.id == request.categoryID }) else {
            throw DataManagerError.notFound
        }
        
        let positiveCash = Cash(request.amount, currency: sourceAsset.valuationCurrency)
        let sourceCash: Cash
        let type: TransactionType
        
        switch request.mode {
        case .expense:
            sourceCash = -positiveCash
            type = .operation
        case .income:
            sourceCash = positiveCash
            type = .operation
        case .transfer:
            guard
                let destinationAssetID = request.destinationAssetID,
                let destinationAmount = request.destinationAmount,
                let destinationAsset = assets.first(where: { $0.id == destinationAssetID })
            else {
                throw DataManagerError.notFound
            }
            
            let destinationCash = Cash(destinationAmount, currency: destinationAsset.valuationCurrency)
            sourceCash = -positiveCash
            type = .transfer(
                destiationAssetID: destinationAssetID,
                destiationCash: destinationCash
            )
        }
        
        let now = Date()
        return Transaction(
            id: editingTransaction?.id ?? UUID(),
            title: request.title,
            note: request.note,
            cash: sourceCash,
            categoryID: request.categoryID,
            tags: editingTransaction?.tags ?? [],
            transactionDate: request.date,
            assetID: request.sourceAssetID,
            type: type,
            createdAt: editingTransaction?.createdAt ?? now,
            updatedAt: now,
            source: editingTransaction?.source ?? .manual,
            isHidden: editingTransaction?.isHidden ?? false
        )
    }
    
    private func makeFormModel(from transaction: Transaction) -> TransactionAddFormModel {
        let mode: TransactionAddMode
        let destinationAssetID: UUID?
        let destinationAmountText: String?
        
        switch transaction.type {
        case .operation:
            mode = transaction.cash.minorUnits > 0 ? .income : .expense
            destinationAssetID = nil
            destinationAmountText = nil
        case .transfer(let transactionDestinationAssetID, let destinationCash):
            mode = .transfer
            destinationAssetID = transactionDestinationAssetID
            destinationAmountText = makeAmountInputText(for: destinationCash)
        }
        
        return TransactionAddFormModel(
            title: transaction.title,
            amountText: makeAmountInputText(for: transaction.cash),
            destinationAmountText: destinationAmountText,
            mode: mode,
            sourceAssetID: transaction.assetID,
            destinationAssetID: destinationAssetID,
            categoryID: transaction.categoryID,
            date: transaction.transactionDate,
            note: transaction.note
        )
    }
    
    private func makeAmountInputText(for cash: Cash) -> String {
        abs(cash.decimalValue).formattedNumber(
            groupingSeparator: "",
            maximumFractionDigits: cash.currency.fractionalDigits
        )
    }
}
