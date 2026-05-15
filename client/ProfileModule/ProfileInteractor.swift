import Foundation

@MainActor
protocol ProfileBusinessLogic: AnyObject {
    func viewDidLoad()
    func editProfileTapped()
    func editNameTapped()
    func editName(name: String?)
    func updateAvatar(data: Data)
    func deleteAvatar()
    func selectCurrency(_ currency: Currency)
    func rowSelected(_ rowID: ProfileRowID)
    func changePin(oldPin: String?, firstPin: String?, repeatedPin: String?)
    func deletePin(oldPin: String?)
    func biometrySwitchChanged(isOn: Bool)
    func iCloudSyncSwitchChanged(isOn: Bool)
}

@MainActor
final class ProfileInteractor: ProfileBusinessLogic {
    private let settingsStorage: ProfileSettingsStoring
    private let authStorage: AuthStoring
    private let avatarStorage: ProfileAvatarStoring
    private let biometryAuthenticator: AuthBiometryAuthenticating
    private let presenter: ProfilePresentationLogic
    
    private var settings: ProfileSettings
    private var avatarData: Data?
    
    init(
        settingsStorage: ProfileSettingsStoring,
        authStorage: AuthStoring,
        avatarStorage: ProfileAvatarStoring,
        biometryAuthenticator: AuthBiometryAuthenticating,
        presenter: ProfilePresentationLogic
    ) {
        self.settingsStorage = settingsStorage
        self.authStorage = authStorage
        self.avatarStorage = avatarStorage
        self.biometryAuthenticator = biometryAuthenticator
        self.presenter = presenter
        self.settings = settingsStorage.loadSettings()
    }
    
    func viewDidLoad() {
        presentProfile()
        requestNameIfNeeded()
        loadAvatar()
    }
    
    func editProfileTapped() {
        presenter.presentEditOptions(hasAvatar: avatarData != nil)
    }
    
    func editNameTapped() {
        presenter.presentNameRequest()
    }
    
    func editName(name: String?) {
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        settings.displayName = trimmedName?.isEmpty == false ? trimmedName : nil
        settings.didAskDisplayName = true
        settingsStorage.saveSettings(settings)
        presentProfile()
    }
    
    func updateAvatar(data: Data) {
        guard avatarStorage.saveAvatarData(data) else {
            presenter.presentError(message: "Не удалось сохранить аватарку")
            return
        }
        
        avatarData = data
        presentProfile()
    }
    
    func deleteAvatar() {
        guard avatarStorage.deleteAvatarData() else {
            presenter.presentError(message: "Не удалось удалить аватарку")
            return
        }
        
        avatarData = nil
        presentProfile()
    }
    
    func selectCurrency(_ currency: Currency) {
        settings.mainCurrencyRawValue = currency.rawValue
        settingsStorage.saveSettings(settings)
        presentProfile()
    }
    
    func rowSelected(_ rowID: ProfileRowID) {
        switch rowID {
        case .goals:
            presenter.presentGoals()
        case .mainCurrency:
            presenter.presentCurrencyPicker(selectedCurrency: settings.mainCurrency, currencies: Currency.allCases)
        case .theme:
            presenter.presentTheme()
        case .changePin:
            presenter.presentPinPrompt(hasExistingPin: authStorage.loadConfiguration()?.pinCode != nil)
        case .deletePin:
            presenter.presentPinDeletePrompt()
        case .biometry, .iCloudSync:
            break
        case .about:
            presenter.presentAbout()
        }
    }
    
    func changePin(oldPin: String?, firstPin: String?, repeatedPin: String?) {
        guard let firstPin = normalizedPin(firstPin),
              let repeatedPin = normalizedPin(repeatedPin) else {
            presenter.presentError(message: "Пинкод должен состоять из 4 цифр")
            return
        }
        
        guard firstPin == repeatedPin else {
            presenter.presentError(message: "Пинкоды не совпадают")
            return
        }
        
        var configuration = authStorage.loadConfiguration() ?? AuthConfiguration(
            pinCode: nil,
            isBiometryEnabled: false,
            didCompleteInitialSetup: true
        )
        
        if let existingPin = configuration.pinCode {
            guard let oldPin = normalizedPin(oldPin) else {
                presenter.presentError(message: "Старый пинкод должен состоять из 4 цифр")
                return
            }
            
            guard oldPin == existingPin else {
                presenter.presentError(message: "Старый пинкод введен неверно")
                return
            }
        }
        
        configuration = AuthConfiguration(
            pinCode: firstPin,
            isBiometryEnabled: configuration.isBiometryEnabled,
            didCompleteInitialSetup: true
        )
        
        if authStorage.saveConfiguration(configuration) {
            presenter.presentMessage("Пинкод обновлен")
            presentProfile()
        } else {
            presenter.presentError(message: "Не удалось сохранить пинкод")
        }
    }
    
    func deletePin(oldPin: String?) {
        guard let configuration = authStorage.loadConfiguration(),
              let existingPin = configuration.pinCode else {
            presenter.presentMessage("Пинкод уже удален")
            presentProfile()
            return
        }
        
        guard let oldPin = normalizedPin(oldPin) else {
            presenter.presentError(message: "Старый пинкод должен состоять из 4 цифр")
            return
        }
        
        guard oldPin == existingPin else {
            presenter.presentError(message: "Старый пинкод введен неверно")
            return
        }
        
        let updatedConfiguration = AuthConfiguration(
            pinCode: nil,
            isBiometryEnabled: false,
            didCompleteInitialSetup: true
        )
        
        if authStorage.saveConfiguration(updatedConfiguration) {
            presenter.presentMessage("Пинкод удален")
            presentProfile()
        } else {
            presenter.presentError(message: "Не удалось удалить пинкод")
        }
    }
    
    func biometrySwitchChanged(isOn: Bool) {
        let configuration = authStorage.loadConfiguration() ?? AuthConfiguration(
            pinCode: nil,
            isBiometryEnabled: false,
            didCompleteInitialSetup: true
        )
        
        guard configuration.pinCode != nil || !isOn else {
            presenter.presentError(message: "Сначала создайте пинкод")
            presentProfile()
            return
        }
        
        guard !isOn || biometryAuthenticator.availableBiometryKind() != .none else {
            presenter.presentError(message: "Биометрия недоступна на устройстве")
            presentProfile()
            return
        }
        
        if isOn {
            Task {
                let isAuthenticated = await biometryAuthenticator.authenticate(
                    reason: "Подтвердите включение входа по биометрии"
                )
                
                guard isAuthenticated else {
                    presenter.presentError(message: "Не удалось подтвердить биометрию")
                    presentProfile()
                    return
                }
                
                saveBiometryState(true, configuration: configuration)
            }
            return
        }
        
        saveBiometryState(false, configuration: configuration)
    }
    
    func iCloudSyncSwitchChanged(isOn: Bool) {
        settings.isICloudSyncEnabled = isOn
        settingsStorage.saveSettings(settings)
        presenter.presentMessage("Сервис синхронизации будет подключен позже")
        presentProfile()
    }
    
    private func loadAvatar() {
        Task {
            avatarData = await avatarStorage.loadAvatarData()
            presentProfile()
        }
    }
    
    private func requestNameIfNeeded() {
        guard settings.displayName?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false,
              !settings.didAskDisplayName else {
            return
        }
        
        settings.didAskDisplayName = true
        settingsStorage.saveSettings(settings)
        presenter.presentNameRequest()
    }
    
    private func presentProfile() {
        presenter.present(profile: ProfileData(
            settings: settings,
            authConfiguration: authStorage.loadConfiguration(),
            biometryKind: biometryAuthenticator.availableBiometryKind(),
            avatarData: avatarData
        ))
    }
    
    private func normalizedPin(_ value: String?) -> String? {
        guard let value else {
            return nil
        }
        
        let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedValue.count == 4,
              trimmedValue.allSatisfy(\.isNumber) else {
            return nil
        }
        
        return trimmedValue
    }
    
    private func saveBiometryState(_ isEnabled: Bool, configuration: AuthConfiguration) {
        let updatedConfiguration = AuthConfiguration(
            pinCode: configuration.pinCode,
            isBiometryEnabled: isEnabled,
            didCompleteInitialSetup: true
        )
        
        if authStorage.saveConfiguration(updatedConfiguration) {
            presentProfile()
        } else {
            presenter.presentError(message: "Не удалось сохранить настройки входа")
            presentProfile()
        }
    }
}
