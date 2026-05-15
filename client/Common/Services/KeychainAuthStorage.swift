import Foundation

struct KeychainAuthStorage: AuthStoring {
    private let key = "auth.configuration"
    
    func loadConfiguration() -> AuthConfiguration? {
        KeychainService.get(AuthConfiguration.self, for: key)
    }
    
    func saveConfiguration(_ configuration: AuthConfiguration) -> Bool {
        KeychainService.save(configuration, for: key)
    }
    
    var requiresAuthorization: Bool {
        guard let configuration = loadConfiguration() else {
            return true
        }
        
        return !configuration.didCompleteInitialSetup || configuration.pinCode != nil
    }
}
