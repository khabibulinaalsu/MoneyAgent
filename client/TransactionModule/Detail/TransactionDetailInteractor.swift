import Foundation

protocol TransactionDetailBusinessLogic: AnyObject {
    func viewDidLoad()
    func editTransaction(id: UUID)
    func deleteTransaction(id: UUID)
}

final class TransactionDetailInteractor: TransactionDetailBusinessLogic {
    private let transactionID: UUID
    private let dataManager: DataManager
    private let presenter: TransactionDetailPresentationLogic
    
    init(
        transactionID: UUID,
        dataManager: DataManager,
        presenter: TransactionDetailPresentationLogic
    ) {
        self.transactionID = transactionID
        self.dataManager = dataManager
        self.presenter = presenter
    }
    
    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            
            do {
                let data = try await loadTransactionDetail()
                presenter.present(data: data)
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    func editTransaction(id: UUID) {
        presenter.presentEdit(id: id)
    }
    
    func deleteTransaction(id: UUID) {
        Task {
            do {
                try await dataManager.deleteTransaction(id: id)
                presenter.presentDeleted()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    private func loadTransactionDetail() async throws -> TransactionDetailData {
        guard let transaction = try await dataManager.transaction(id: transactionID) else {
            throw DataManagerError.notFound
        }
        
        async let category = dataManager.category(id: transaction.categoryID)
        async let sourceAsset = dataManager.asset(id: transaction.assetID)
        async let destinationAsset = loadDestinationAsset(for: transaction)
        
        return try await TransactionDetailData(
            transaction: transaction,
            category: category,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset
        )
    }
    
    private func loadDestinationAsset(for transaction: Transaction) async throws -> Asset? {
        switch transaction.type {
        case .operation:
            return nil
        case .transfer(let destinationAssetID, _):
            return try await dataManager.asset(id: destinationAssetID)
        }
    }
}
