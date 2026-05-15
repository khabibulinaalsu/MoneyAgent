import Foundation

struct AuthConfiguration: Codable {
    let pinCode: String?
    let isBiometryEnabled: Bool
    let didCompleteInitialSetup: Bool
}

enum AuthBiometryKind {
    case none
    case touchID
    case faceID
    
    var title: String {
        switch self {
        case .none:
            return "Биометрия"
        case .touchID:
            return "Touch ID"
        case .faceID:
            return "Face ID"
        }
    }
    
    var iconName: String {
        switch self {
        case .none:
            return "lock.fill"
        case .touchID:
            return "touchid"
        case .faceID:
            return "faceid"
        }
    }
}

enum AuthPinEntryMode {
    case create
    case confirm
    case login
}

struct AuthOnboardingViewModel {
    let title: String
    let subtitle: String
}

struct AuthPinViewModel {
    let title: String
    let subtitle: String
    let digitsCount: Int
    let showsBiometryButton: Bool
    let biometryTitle: String
    let biometryIconName: String
}

struct AuthBiometryPromptViewModel {
    let title: String
    let message: String
    let enableTitle: String
    let skipTitle: String
}

enum AuthViewState {
    case onboarding(AuthOnboardingViewModel)
    case pin(AuthPinViewModel)
    case biometryPrompt(AuthBiometryPromptViewModel)
    case error(String)
}
