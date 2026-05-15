import UIKit

@MainActor
protocol TransactionListRoutingLogic: AnyObject {
    func routeToAdd(from viewController: TransactionListViewController?)
    func routeToDetail(transactionID: UUID, from viewController: UIViewController?)
}

@MainActor
final class TransactionListRouter: TransactionListRoutingLogic {
    private let dataManager: DataManager
    
    init(dataManager: DataManager) {
        self.dataManager = dataManager
    }
    
    func routeToAdd(from viewController: TransactionListViewController?) {
        presentAdd(editingTransactionID: nil, from: viewController)
    }
    
    func routeToDetail(transactionID: UUID, from viewController: UIViewController?) {
        let listViewController = viewController as? TransactionListViewController
        let detailViewController = TransactionModule.createDetail(
            transactionID: transactionID,
            dataManager: dataManager,
            onEdit: { [weak self, weak listViewController] id in
                listViewController?.dismiss(animated: true) {
                    self?.presentAdd(editingTransactionID: id, from: listViewController)
                }
            },
            onDelete: { [weak listViewController] in
                listViewController?.reload()
            }
        )
        detailViewController.modalPresentationStyle = .pageSheet
        
        if let sheetPresentationController = detailViewController.sheetPresentationController {
            sheetPresentationController.detents = [.large()]
            sheetPresentationController.prefersGrabberVisible = true
            sheetPresentationController.preferredCornerRadius = 28
        }
        
        viewController?.present(detailViewController, animated: true)
    }
    
    private func presentAdd(editingTransactionID: UUID?, from viewController: TransactionListViewController?) {
        let addViewController = TransactionModule.createAdd(
            dataManager: dataManager,
            editingTransactionID: editingTransactionID
        ) { [weak viewController] in
            viewController?.reload()
        }
        let navigationController = UINavigationController(rootViewController: addViewController)
        navigationController.modalPresentationStyle = .formSheet
        viewController?.present(navigationController, animated: true)
    }
}
