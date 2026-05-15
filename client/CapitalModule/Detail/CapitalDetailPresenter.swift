import Foundation

@MainActor
protocol CapitalDetailDisplayLogic: AnyObject {
    func display(state: CapitalDetailViewState)
}

@MainActor
protocol CapitalDetailPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: CapitalDetailData)
    func presentArchived()
    func presentUnarchived()
    func presentDeleted()
    func present(error: Error)
}

@MainActor
final class CapitalDetailPresenter: CapitalDetailPresentationLogic {
    weak var view: CapitalDetailDisplayLogic?

    func presentLoading() {
        view?.display(state: .loading)
    }

    func present(data: CapitalDetailData) {
        view?.display(state: .content(AssetDetailModel(data: data)))
    }

    func presentArchived() {
        view?.display(state: .archived)
    }

    func presentUnarchived() {
        view?.display(state: .unarchived)
    }

    func presentDeleted() {
        view?.display(state: .deleted)
    }

    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить детали ассета"))
    }
}
