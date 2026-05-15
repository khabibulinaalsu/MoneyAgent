import Foundation

@MainActor
protocol AuthBusinessLogic: AnyObject {
    func viewDidLoad()
    func createPinTapped()
    func skipTapped()
    func enableBiometryAfterPinConfirmationTapped()
    func skipBiometryAfterPinConfirmationTapped()
    func numberTapped(_ number: Int)
    func deleteTapped()
    func authenticateWithBiometryTapped()
}

protocol AuthStoring {
    func loadConfiguration() -> AuthConfiguration?
    func saveConfiguration(_ configuration: AuthConfiguration) -> Bool
}

protocol AuthBiometryAuthenticating {
    func availableBiometryKind() -> AuthBiometryKind
    func authenticate(reason: String) async -> Bool
}

@MainActor
final class AuthInteractor: AuthBusinessLogic {
    private enum Flow {
        case onboarding
        case createPin
        case confirmPin(originalPin: String)
        case chooseBiometry(pin: String)
        case login(pin: String, isBiometryEnabled: Bool)
    }
    
    private let storage: AuthStoring
    private let biometryAuthenticator: AuthBiometryAuthenticating
    private let presenter: AuthPresentationLogic
    
    private var flow: Flow = .onboarding
    private var enteredDigits = ""
    
    init(
        storage: AuthStoring,
        biometryAuthenticator: AuthBiometryAuthenticating,
        presenter: AuthPresentationLogic
    ) {
        self.storage = storage
        self.biometryAuthenticator = biometryAuthenticator
        self.presenter = presenter
    }
    
    func viewDidLoad() {
        let configuration = storage.loadConfiguration()
        
        if let pinCode = configuration?.pinCode {
            let isBiometryEnabled = configuration?.isBiometryEnabled == true
            flow = .login(pin: pinCode, isBiometryEnabled: isBiometryEnabled)
            enteredDigits = ""
            presentCurrentPinState()
            
            if isBiometryEnabled, biometryAuthenticator.availableBiometryKind() != .none {
                authenticateWithBiometryTapped()
            }
            return
        }
        
        if configuration?.didCompleteInitialSetup == true {
            presenter.presentAuthorized()
            return
        }
        
        flow = .onboarding
        presenter.presentOnboarding()
    }
    
    func createPinTapped() {
        flow = .createPin
        enteredDigits = ""
        presentCurrentPinState()
    }
    
    func skipTapped() {
        let configuration = AuthConfiguration(
            pinCode: nil,
            isBiometryEnabled: false,
            didCompleteInitialSetup: true
        )
        
        if storage.saveConfiguration(configuration) {
            presenter.presentAuthorized()
        } else {
            presenter.presentError(message: "Не удалось сохранить настройки входа")
        }
    }
    
    func enableBiometryAfterPinConfirmationTapped() {
        guard case .chooseBiometry(let pin) = flow else {
            return
        }
        
        Task {
            let isAuthenticated = await biometryAuthenticator.authenticate(
                reason: "Подтвердите биометрию для входа в MoneyAgent"
            )
            
            if !isAuthenticated {
                presenter.presentError(message: "Не удалось подтвердить биометрию")
            }
            
            saveConfirmedPin(pin, isBiometryEnabled: isAuthenticated)
        }
    }
    
    func skipBiometryAfterPinConfirmationTapped() {
        guard case .chooseBiometry(let pin) = flow else {
            return
        }
        
        saveConfirmedPin(pin, isBiometryEnabled: false)
    }
    
    func numberTapped(_ number: Int) {
        guard (0...9).contains(number), enteredDigits.count < 4 else {
            return
        }
        
        enteredDigits.append(String(number))
        presentCurrentPinState()
        
        guard enteredDigits.count == 4 else {
            return
        }
        
        handleCompletedPin()
    }
    
    func deleteTapped() {
        guard !enteredDigits.isEmpty else {
            return
        }
        
        enteredDigits.removeLast()
        presentCurrentPinState()
    }
    
    func authenticateWithBiometryTapped() {
        guard case .login(_, let isBiometryEnabled) = flow, isBiometryEnabled else {
            return
        }
        
        Task {
            let isAuthenticated = await biometryAuthenticator.authenticate(
                reason: "Подтвердите вход в MoneyAgent"
            )
            
            if isAuthenticated {
                presenter.presentAuthorized()
            }
        }
    }
    
    private func handleCompletedPin() {
        switch flow {
        case .onboarding:
            enteredDigits = ""
            presenter.presentOnboarding()
        case .createPin:
            let pin = enteredDigits
            flow = .confirmPin(originalPin: pin)
            enteredDigits = ""
            presentCurrentPinState()
        case .confirmPin(let originalPin):
            guard enteredDigits == originalPin else {
                enteredDigits = ""
                presenter.presentError(message: "Пинкоды не совпадают")
                presentCurrentPinState()
                return
            }
            
            presentBiometryChoiceOrSavePin(originalPin)
        case .chooseBiometry:
            return
        case .login(let pin, _):
            if enteredDigits == pin {
                presenter.presentAuthorized()
            } else {
                enteredDigits = ""
                presenter.presentError(message: "Неверный пинкод")
                presentCurrentPinState()
            }
        }
    }
    
    private func presentBiometryChoiceOrSavePin(_ pin: String) {
        let biometryKind = biometryAuthenticator.availableBiometryKind()
        guard biometryKind != .none else {
            saveConfirmedPin(pin, isBiometryEnabled: false)
            return
        }
        
        flow = .chooseBiometry(pin: pin)
        enteredDigits = ""
        presenter.presentBiometryPrompt(biometryKind: biometryKind)
    }
    
    private func saveConfirmedPin(_ pin: String, isBiometryEnabled: Bool) {
        let configuration = AuthConfiguration(
            pinCode: pin,
            isBiometryEnabled: isBiometryEnabled,
            didCompleteInitialSetup: true
        )
        
        if storage.saveConfiguration(configuration) {
            presenter.presentAuthorized()
        } else {
            presenter.presentError(message: "Не удалось сохранить пинкод")
        }
    }
    
    private func presentCurrentPinState() {
        let biometryKind = biometryAuthenticator.availableBiometryKind()
        let pinMode: AuthPinEntryMode
        let showsBiometryButton: Bool
        
        switch flow {
        case .onboarding:
            return
        case .createPin:
            pinMode = .create
            showsBiometryButton = false
        case .confirmPin:
            pinMode = .confirm
            showsBiometryButton = false
        case .chooseBiometry:
            return
        case .login(_, let isBiometryEnabled):
            pinMode = .login
            showsBiometryButton = isBiometryEnabled && biometryKind != .none
        }
        
        presenter.presentPin(
            mode: pinMode,
            digitsCount: enteredDigits.count,
            biometryKind: biometryKind,
            showsBiometryButton: showsBiometryButton
        )
    }
}
