import UIKit

@MainActor
protocol CapitalListRoutingLogic: AnyObject {
    func routeToAdd(from viewController: CapitalListViewController?)
    func routeToDetail(assetID: UUID, from viewController: UIViewController?)
    func routeToEdit(assetID: UUID, from viewController: UIViewController?, onSave: (() -> Void)?)
}

@MainActor
final class CapitalListRouter: CapitalListRoutingLogic {
    private let dataManager: DataManager
    
    init(dataManager: DataManager) {
        self.dataManager = dataManager
    }
    
    func routeToAdd(from viewController: CapitalListViewController?) {
        let addViewController = CapitalModule.createAdd(dataManager: dataManager) { [weak viewController] in
            viewController?.reload()
        }
        let navigationController = UINavigationController(rootViewController: addViewController)
        navigationController.modalPresentationStyle = .formSheet
        viewController?.present(navigationController, animated: true)
    }

    func routeToDetail(assetID: UUID, from viewController: UIViewController?) {
        let listViewController = viewController as? CapitalListViewController
        var detailViewController: CapitalDetailViewController!
        detailViewController = CapitalModule.createDetail(
            assetID: assetID,
            dataManager: dataManager,
            onArchive: { [weak listViewController] in
                listViewController?.reload()
            },
            onUnarchive: { [weak listViewController] in
                listViewController?.reload()
            },
            onDelete: { [weak listViewController] in
                listViewController?.reload()
            },
            onEdit: { [weak self, weak listViewController] editedAssetID in
                let presenter = listViewController?.presentedViewController ?? listViewController
                self?.routeToEdit(
                    assetID: editedAssetID,
                    from: presenter,
                    onSave: {
                        listViewController?.reload()
                        (listViewController?.presentedViewController as? CapitalDetailViewController)?
                            .reloadDetails()
                    }
                )
            }
        )
        detailViewController.modalPresentationStyle = .pageSheet

        if let sheetPresentationController = detailViewController.sheetPresentationController {
            let fittingWidth = viewController?.view.window?.bounds.width
                ?? viewController?.view.bounds.width
                ?? 390
            let contentDetent = UISheetPresentationController.Detent.custom { context in
                let fittingHeight = detailViewController.fittingHeight(for: fittingWidth)
                return min(fittingHeight, context.maximumDetentValue)
            }

            sheetPresentationController.detents = [contentDetent]
            sheetPresentationController.prefersGrabberVisible = true
            sheetPresentationController.preferredCornerRadius = 28
        }

        viewController?.present(detailViewController, animated: true)
    }

    func routeToEdit(assetID: UUID, from viewController: UIViewController?, onSave: (() -> Void)? = nil) {
        let editViewController = CapitalModule.createEdit(
            assetID: assetID,
            dataManager: dataManager
        ) {
            onSave?()
        }
        let navigationController = UINavigationController(rootViewController: editViewController)
        navigationController.modalPresentationStyle = .formSheet
        viewController?.present(navigationController, animated: true)
    }
}
