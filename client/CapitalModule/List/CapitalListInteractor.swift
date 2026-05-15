import Foundation

protocol CapitalListBusinessLogic: AnyObject {
    func viewDidLoad()
    func reload()
    func addAsset()
    func selectAsset(id: UUID)
    func selectFilter(_ filter: CapitalAssetStateFilter)
}

final class CapitalListInteractor: CapitalListBusinessLogic {
    private let dataManager: DataManager
    private let presenter: CapitalListPresentationLogic
    private var selectedFilter: CapitalAssetStateFilter = .active
    
    init(
        dataManager: DataManager,
        presenter: CapitalListPresentationLogic
    ) {
        self.dataManager = dataManager
        self.presenter = presenter
    }
    
    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            await loadAssets()
        }
    }
    
    func reload() {
        Task {
            await loadAssets()
        }
    }
    
    func addAsset() {
        presenter.presentAdd()
    }

    func selectAsset(id: UUID) {
        presenter.presentDetail(id: id)
    }

    func selectFilter(_ filter: CapitalAssetStateFilter) {
        selectedFilter = filter
        Task {
            presenter.presentLoading()
            await loadAssets()
        }
    }
    
    private func loadAssets() async {
        do {
            let assets = try await dataManager.fetchAssets()
                .filter { selectedFilter.includes($0) }
            var items: [CapitalAssetListItem] = []
            
            for asset in assets {
                items.append(CapitalAssetListItem(
                    asset: asset,
                    currentValue: await asset.currentValue()
                ))
            }
            
            presenter.present(data: CapitalListData(
                items: items,
                selectedFilter: selectedFilter
            ))
        } catch {
            presenter.present(error: error)
        }
    }
}
