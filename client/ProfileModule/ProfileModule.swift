import UIKit

enum ProfileModule {
    @MainActor
    static func create() -> ProfileViewController {
        let router = ProfileRouter()
        let presenter = ProfilePresenter(router: router)
        let interactor = ProfileInteractor(
            settingsStorage: UserDefaultsProfileSettingsStorage(),
            authStorage: KeychainAuthStorage(),
            avatarStorage: UserDefaultsProfileAvatarStorage(),
            biometryAuthenticator: LocalAuthBiometryAuthenticator(),
            presenter: presenter
        )
        let viewController = ProfileViewController(interactor: interactor)
        
        presenter.view = viewController
        router.interactor = interactor
        
        return viewController
    }
}
