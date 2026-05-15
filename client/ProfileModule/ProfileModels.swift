import Foundation

struct ProfileSettings: Codable {
    var displayName: String?
    var didAskDisplayName: Bool
    var mainCurrencyRawValue: String
    var selectedThemeTitle: String
    var isICloudSyncEnabled: Bool
    
    var mainCurrency: Currency {
        Currency(rawValue: mainCurrencyRawValue) ?? .rub
    }
    
    static let `default` = ProfileSettings(
        displayName: nil,
        didAskDisplayName: false,
        mainCurrencyRawValue: Currency.rub.rawValue,
        selectedThemeTitle: "Системная",
        isICloudSyncEnabled: false
    )
}

struct ProfileData {
    let settings: ProfileSettings
    let authConfiguration: AuthConfiguration?
    let biometryKind: AuthBiometryKind
    let avatarData: Data?
}

struct ProfileViewModel {
    let avatarData: Data?
    let displayName: String
    let sections: [ProfileSectionViewModel]
}

struct ProfileSectionViewModel {
    let title: String?
    let rows: [ProfileRowViewModel]
}

struct ProfileRowViewModel {
    let id: ProfileRowID
    let title: String
    let subtitle: String?
    let iconName: String
    let accessory: ProfileRowAccessory
}

enum ProfileRowID {
    case goals
    case mainCurrency
    case theme
    case changePin
    case deletePin
    case biometry
    case iCloudSync
    case about
}

enum ProfileRowAccessory {
    case disclosure
    case value(String)
    case toggle(isOn: Bool, isEnabled: Bool)
}

struct ProfileNamePromptViewModel {
    let title: String
    let message: String
    let placeholder: String
    let saveTitle: String
    let laterTitle: String
}

struct ProfilePinPromptViewModel {
    let title: String
    let message: String
    let oldPlaceholder: String?
    let firstPlaceholder: String
    let secondPlaceholder: String
    let saveTitle: String
    let cancelTitle: String
}

struct ProfilePinDeletePromptViewModel {
    let title: String
    let message: String
    let oldPlaceholder: String
    let deleteTitle: String
    let cancelTitle: String
}

struct ProfileEditOptionsViewModel {
    let title: String
    let editNameTitle: String
    let chooseAvatarTitle: String
    let removeAvatarTitle: String?
    let cancelTitle: String
}

struct ProfileAboutViewModel {
    let title: String
    let sections: [ProfileAboutSectionViewModel]
}

struct ProfileAboutSectionViewModel {
    let title: String?
    var rows: [ProfileAboutRowViewModel]
}

struct ProfileAboutRowViewModel {
    let id: ProfileAboutRowID
    let title: String
    let accessory: ProfileAboutRowAccessory
}

enum ProfileAboutRowID {
    case staticInfo
    case demoMode
}

enum ProfileAboutRowAccessory {
    case value(String)
    case toggle(isOn: Bool, isEnabled: Bool)
}

enum ProfileViewState {
    case content(ProfileViewModel)
    case editOptions(ProfileEditOptionsViewModel)
    case namePrompt(ProfileNamePromptViewModel)
    case pinPrompt(ProfilePinPromptViewModel)
    case pinDeletePrompt(ProfilePinDeletePromptViewModel)
    case message(String)
    case error(String)
}
