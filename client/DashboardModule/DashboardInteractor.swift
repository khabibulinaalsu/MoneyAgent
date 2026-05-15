import Foundation

protocol DashboardBusinessLogic: AnyObject {
    func viewDidLoad()
    func reload()
}

final class DashboardInteractor: DashboardBusinessLogic {
    private let dataManager: DataManager
    private let settingsStorage: ProfileSettingsStoring
    private let presenter: DashboardPresentationLogic

    init(
        dataManager: DataManager,
        settingsStorage: ProfileSettingsStoring,
        presenter: DashboardPresentationLogic
    ) {
        self.dataManager = dataManager
        self.settingsStorage = settingsStorage
        self.presenter = presenter
    }

    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            await loadDashboard()
        }
    }

    func reload() {
        Task {
            await loadDashboard()
        }
    }

    private func loadDashboard() async {
        do {
            let settings = settingsStorage.loadSettings()
            let transactions = try await dataManager.fetchTransactions()
            let categories = try await dataManager.fetchCategories()
            let assets = try await dataManager.fetchAssets()

            presenter.present(data: DashboardData(
                transactions: transactions,
                categories: categories,
                assets: assets,
                settings: settings
            ))
        } catch {
            presenter.present(error: error)
        }
    }
}
