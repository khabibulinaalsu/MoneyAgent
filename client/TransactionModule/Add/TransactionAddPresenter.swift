import UIKit

@MainActor
protocol TransactionAddDisplayLogic: AnyObject {
    func display(state: TransactionAddViewState)
}

@MainActor
protocol TransactionAddPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: TransactionAddData)
    func presentCodeScanner(onResult: @escaping (String) -> Void)
    func present(scannedCode: TransactionAddScannedCodeModel)
    func present(autocomplete: TransactionAddAutocompleteModel)
    func presentSaved()
    func present(error: Error)
    func present(errorMessage: String)
}

@MainActor
final class TransactionAddPresenter: TransactionAddPresentationLogic {
    weak var view: TransactionAddDisplayLogic?
    private let router: TransactionAddRoutingLogic
    
    init(router: TransactionAddRoutingLogic) {
        self.router = router
    }
    
    func presentLoading() {
        view?.display(state: .loading)
    }
    
    func present(data: TransactionAddData) {
        view?.display(state: .content(data))
    }
    
    func presentCodeScanner(onResult: @escaping (String) -> Void) {
        router.routeToCodeScanner(
            from: view as? UIViewController,
            onResult: onResult,
            onError: { [weak self] message in
                self?.present(errorMessage: message)
            }
        )
    }
    
    func present(scannedCode: TransactionAddScannedCodeModel) {
        view?.display(state: .scannedCode(scannedCode))
    }
    
    func present(autocomplete: TransactionAddAutocompleteModel) {
        view?.display(state: .autocomplete(autocomplete))
    }
    
    func presentSaved() {
        view?.display(state: .saved)
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось выполнить действие"))
    }
    
    func present(errorMessage: String) {
        view?.display(state: .error(errorMessage))
    }
}
