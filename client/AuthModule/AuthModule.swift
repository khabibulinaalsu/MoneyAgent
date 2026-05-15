import UIKit

enum AuthModule {
    @MainActor
    static func create() -> AuthViewController {
        let router = AuthRouter()
        let presenter = AuthPresenter(router: router)
        let interactor = AuthInteractor(
            storage: KeychainAuthStorage(),
            biometryAuthenticator: LocalAuthBiometryAuthenticator(),
            presenter: presenter
        )
        let viewController = AuthViewController(interactor: interactor)
        
        presenter.view = viewController
        
        return viewController
    }
    
    static var shouldShowAuthentication: Bool {
        KeychainAuthStorage().requiresAuthorization
    }
}
