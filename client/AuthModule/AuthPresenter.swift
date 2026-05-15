import UIKit

@MainActor
protocol AuthDisplayLogic: AnyObject {
    func display(state: AuthViewState)
}

@MainActor
protocol AuthPresentationLogic: AnyObject {
    func presentOnboarding()
    func presentPin(
        mode: AuthPinEntryMode,
        digitsCount: Int,
        biometryKind: AuthBiometryKind,
        showsBiometryButton: Bool
    )
    func presentBiometryPrompt(biometryKind: AuthBiometryKind)
    func presentError(message: String)
    func presentAuthorized()
}

@MainActor
final class AuthPresenter: AuthPresentationLogic {
    weak var view: AuthDisplayLogic?
    
    private let router: AuthRoutingLogic
    
    init(router: AuthRoutingLogic) {
        self.router = router
    }
    
    func presentOnboarding() {
        view?.display(state: .onboarding(AuthOnboardingViewModel(
            title: "Защита входа",
            subtitle: "Создайте 4-значный пинкод для быстрого доступа к приложению или пропустите настройку."
        )))
    }
    
    func presentPin(
        mode: AuthPinEntryMode,
        digitsCount: Int,
        biometryKind: AuthBiometryKind,
        showsBiometryButton: Bool
    ) {
        let title: String
        let subtitle: String
        
        switch mode {
        case .create:
            title = "Создайте пинкод"
            subtitle = "Введите 4 цифры"
        case .confirm:
            title = "Подтвердите пинкод"
            subtitle = "Повторите 4 цифры"
        case .login:
            title = "Введите пинкод"
            subtitle = "Подтвердите вход в MoneyAgent"
        }
        
        view?.display(state: .pin(AuthPinViewModel(
            title: title,
            subtitle: subtitle,
            digitsCount: digitsCount,
            showsBiometryButton: showsBiometryButton,
            biometryTitle: biometryKind.title,
            biometryIconName: biometryKind.iconName
        )))
    }
    
    func presentBiometryPrompt(biometryKind: AuthBiometryKind) {
        view?.display(state: .biometryPrompt(AuthBiometryPromptViewModel(
            title: "Включить вход по \(biometryKind.title)?",
            message: "После подтверждения вы сможете быстрее входить в MoneyAgent.",
            enableTitle: "Включить",
            skipTitle: "Не сейчас"
        )))
    }
    
    func presentError(message: String) {
        view?.display(state: .error(message))
    }
    
    func presentAuthorized() {
        router.routeToMain(from: view as? UIViewController)
    }
}
