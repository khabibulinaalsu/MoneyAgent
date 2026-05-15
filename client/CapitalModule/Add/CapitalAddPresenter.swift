import UIKit

@MainActor
protocol CapitalAddDisplayLogic: AnyObject {
    func display(state: CapitalAddViewState)
}

@MainActor
protocol CapitalAddPresentationLogic: AnyObject {
    func present(data: CapitalAddData)
    func presentSaved()
    func present(error: Error)
}

@MainActor
final class CapitalAddPresenter: CapitalAddPresentationLogic {
    weak var view: CapitalAddDisplayLogic?
    
    func present(data: CapitalAddData) {
        view?.display(state: .content(data))
    }
    
    func presentSaved() {
        view?.display(state: .saved)
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось сохранить ассет"))
    }
}
