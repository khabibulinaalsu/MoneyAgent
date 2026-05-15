import Foundation

protocol CapitalDetailBusinessLogic: AnyObject {
    func viewDidLoad()
    func archiveAsset(id: UUID)
    func unarchiveAsset(id: UUID)
    func deleteAsset(id: UUID)
}

final class CapitalDetailInteractor: CapitalDetailBusinessLogic {
    private let assetID: UUID
    private let dataManager: DataManager
    private let presenter: CapitalDetailPresentationLogic

    init(
        assetID: UUID,
        dataManager: DataManager,
        presenter: CapitalDetailPresentationLogic
    ) {
        self.assetID = assetID
        self.dataManager = dataManager
        self.presenter = presenter
    }

    func viewDidLoad() {
        Task {
            presenter.presentLoading()

            do {
                let data = try await loadAssetDetail()
                presenter.present(data: data)
            } catch {
                presenter.present(error: error)
            }
        }
    }

    func deleteAsset(id: UUID) {
        Task {
            do {
                guard var asset = try await dataManager.asset(id: id) else {
                    throw DataManagerError.notFound
                }

                asset.state = .deleted
                try await dataManager.updateAsset(asset)
                presenter.presentDeleted()
            } catch {
                presenter.present(error: error)
            }
        }
    }

    func archiveAsset(id: UUID) {
        Task {
            do {
                guard var asset = try await dataManager.asset(id: id) else {
                    throw DataManagerError.notFound
                }

                asset.state = .archived
                try await dataManager.updateAsset(asset)
                presenter.presentArchived()
            } catch {
                presenter.present(error: error)
            }
        }
    }

    func unarchiveAsset(id: UUID) {
        Task {
            do {
                guard var asset = try await dataManager.asset(id: id) else {
                    throw DataManagerError.notFound
                }

                asset.state = .active
                try await dataManager.updateAsset(asset)
                presenter.presentUnarchived()
            } catch {
                presenter.present(error: error)
            }
        }
    }

    private func loadAssetDetail() async throws -> CapitalDetailData {
        guard let asset = try await dataManager.asset(id: assetID), asset.state != .deleted else {
            throw DataManagerError.notFound
        }

        async let currentValue = asset.currentValue()
        async let linkedAsset = loadLinkedAsset(for: asset)

        return try await CapitalDetailData(
            asset: asset,
            currentValue: currentValue,
            linkedAsset: linkedAsset
        )
    }

    private func loadLinkedAsset(for asset: Asset) async throws -> Asset? {
        switch asset.kind {
        case .loan(let details):
            guard let linkedPropertyID = details.linkedPropertyID else {
                return nil
            }

            return try await dataManager.asset(id: linkedPropertyID)
        case .property(let details):
            guard let linkedLoanID = details.linkedLoanID else {
                return nil
            }

            return try await dataManager.asset(id: linkedLoanID)
        default:
            return nil
        }
    }
}
