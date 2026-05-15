import UIKit

enum TransactionModule {
    @MainActor
    static func create() -> TransactionListViewController {
        let dataManager = makeDataManager()
        let router = TransactionListRouter(dataManager: dataManager)
        let presenter = TransactionListPresenter(router: router)
        let interactor = TransactionListInteractor(
            dataManager: dataManager,
            presenter: presenter
        )
        let viewController = TransactionListViewController(interactor: interactor)
        
        presenter.view = viewController
        
        return viewController
    }
    
    @MainActor
    static func createDetail(
        transactionID: UUID,
        dataManager: DataManager,
        onEdit: @escaping (UUID) -> Void,
        onDelete: @escaping () -> Void
    ) -> TransactionDetailViewController {
        let presenter = TransactionDetailPresenter()
        let interactor = TransactionDetailInteractor(
            transactionID: transactionID,
            dataManager: dataManager,
            presenter: presenter
        )
        let viewController = TransactionDetailViewController(
            interactor: interactor,
            onEdit: onEdit,
            onDelete: onDelete
        )
        
        presenter.view = viewController
        
        return viewController
    }
    
    @MainActor
    static func createAdd(
        dataManager: DataManager,
        editingTransactionID: UUID? = nil,
        onSave: @escaping () -> Void
    ) -> TransactionAddViewController {
        let router = TransactionAddRouter(codeScannerService: CodeScannerService())
        let presenter = TransactionAddPresenter(router: router)
        let interactor = TransactionAddInteractor(
            dataManager: dataManager,
            presenter: presenter,
            autocompleteService: TransactionAutocompleteService(),
            editingTransactionID: editingTransactionID
        )
        let viewController = TransactionAddViewController(
            interactor: interactor,
            onSave: onSave
        )
        
        presenter.view = viewController
        
        return viewController
    }
    
    private static func makeDataManager() -> DataManager {
        do {
            return try DataManager()
        } catch {
            do {
                return try DataManager(isStoredInMemoryOnly: true)
            } catch {
                fatalError("Failed to create DataManager: \(error)")
            }
        }
    }
}
