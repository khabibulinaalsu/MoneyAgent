import Foundation

@MainActor
protocol TransactionDetailDisplayLogic: AnyObject {
    func display(state: TransactionDetailViewState)
}

@MainActor
protocol TransactionDetailPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: TransactionDetailData)
    func presentEdit(id: UUID)
    func presentDeleted()
    func present(error: Error)
}

@MainActor
final class TransactionDetailPresenter: TransactionDetailPresentationLogic {
    weak var view: TransactionDetailDisplayLogic?
    
    func presentLoading() {
        view?.display(state: .loading)
    }
    
    func present(data: TransactionDetailData) {
        view?.display(state: .content(TransactionDetailModel(data: data)))
    }
    
    func presentEdit(id: UUID) {
        view?.display(state: .edit(id))
    }
    
    func presentDeleted() {
        view?.display(state: .deleted)
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить детали транзакции"))
    }
}
