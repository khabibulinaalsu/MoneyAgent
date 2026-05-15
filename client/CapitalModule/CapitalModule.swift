import UIKit

enum CapitalModule {
    @MainActor
    static func create() -> CapitalListViewController {
        let dataManager = makeDataManager()
        let router = CapitalListRouter(dataManager: dataManager)
        let presenter = CapitalListPresenter(router: router)
        let interactor = CapitalListInteractor(
            dataManager: dataManager,
            presenter: presenter
        )
        let viewController = CapitalListViewController(interactor: interactor)
        
        presenter.view = viewController
        
        return viewController
    }
    
    @MainActor
    static func createAdd(
        dataManager: DataManager,
        onSave: @escaping () -> Void
    ) -> CapitalAddViewController {
        let presenter = CapitalAddPresenter()
        let interactor = CapitalAddInteractor(
            dataManager: dataManager,
            presenter: presenter,
            formMode: .create
        )
        let viewController = CapitalAddViewController(
            interactor: interactor,
            formMode: .create,
            onSave: onSave
        )
        
        presenter.view = viewController
        
        return viewController
    }

    @MainActor
    static func createEdit(
        assetID: UUID,
        dataManager: DataManager,
        onSave: @escaping () -> Void
    ) -> CapitalAddViewController {
        let presenter = CapitalAddPresenter()
        let interactor = CapitalAddInteractor(
            dataManager: dataManager,
            presenter: presenter,
            formMode: .edit(assetID: assetID)
        )
        let viewController = CapitalAddViewController(
            interactor: interactor,
            formMode: .edit(assetID: assetID),
            onSave: onSave
        )

        presenter.view = viewController

        return viewController
    }

    @MainActor
    static func createDetail(
        assetID: UUID,
        dataManager: DataManager,
        onArchive: @escaping () -> Void,
        onUnarchive: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onEdit: @escaping (UUID) -> Void
    ) -> CapitalDetailViewController {
        let presenter = CapitalDetailPresenter()
        let interactor = CapitalDetailInteractor(
            assetID: assetID,
            dataManager: dataManager,
            presenter: presenter
        )
        let viewController = CapitalDetailViewController(
            interactor: interactor,
            onArchive: onArchive,
            onUnarchive: onUnarchive,
            onDelete: onDelete,
            onEdit: onEdit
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
