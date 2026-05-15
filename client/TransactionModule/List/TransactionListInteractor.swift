import Foundation

protocol TransactionListBusinessLogic: AnyObject {
    func viewDidLoad()
    func reload()
    func addTransaction()
    func selectTransaction(id: UUID)
}

final class TransactionListInteractor: TransactionListBusinessLogic {
    private let dataManager: DataManager
    private let presenter: TransactionListPresentationLogic

    init(
        dataManager: DataManager,
        presenter: TransactionListPresentationLogic
    ) {
        self.dataManager = dataManager
        self.presenter = presenter
    }

    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            await loadTransactions()
        }
    }

    func reload() {
        Task {
            await loadTransactions()
        }
    }

    func addTransaction() {
        presenter.presentAdd()
    }

    func selectTransaction(id: UUID) {
        presenter.presentDetail(id: id)
    }

    private func loadTransactions() async {
        do {
            let transactions = try await dataManager.fetchTransactions()
            let categories = try await dataManager.fetchCategories()
            let assets = try await dataManager.fetchAssets()

            presenter.present(data: TransactionListData(
                transactions: transactions,
                categories: categories,
                assets: assets
            ))
        } catch {
            presenter.present(error: error)
        }
    }
}
