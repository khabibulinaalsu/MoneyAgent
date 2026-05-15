import UIKit

enum DashboardModule {
    @MainActor
    static func create() -> DashboardViewController {
        let dataManager = makeDataManager()
        let presenter = DashboardPresenter()
        let interactor = DashboardInteractor(
            dataManager: dataManager,
            settingsStorage: UserDefaultsProfileSettingsStorage(),
            presenter: presenter
        )
        let viewController = DashboardViewController(interactor: interactor)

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
