import Foundation

protocol ProfileSettingsStoring {
    func loadSettings() -> ProfileSettings
    func saveSettings(_ settings: ProfileSettings)
}

protocol ProfileAvatarStoring: ProfileAvatarLoading {
    func saveAvatarData(_ data: Data) -> Bool
    func deleteAvatarData() -> Bool
}

final class UserDefaultsProfileSettingsStorage: ProfileSettingsStoring {
    private let key = "profile.settings"
    private let userDefaults: UserDefaults
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }
    
    func loadSettings() -> ProfileSettings {
        guard let data = userDefaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(ProfileSettings.self, from: data) else {
            return .default
        }
        
        return settings
    }
    
    func saveSettings(_ settings: ProfileSettings) {
        guard let data = try? JSONEncoder().encode(settings) else {
            return
        }
        
        userDefaults.set(data, forKey: key)
    }
}

final class UserDefaultsProfileAvatarStorage: ProfileAvatarStoring {
    private let key = "profile.avatarData"
    private let userDefaults: UserDefaults
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }
    
    func loadAvatarData() async -> Data? {
        userDefaults.data(forKey: key)
    }
    
    func saveAvatarData(_ data: Data) -> Bool {
        userDefaults.set(data, forKey: key)
        return true
    }
    
    func deleteAvatarData() -> Bool {
        userDefaults.removeObject(forKey: key)
        return true
    }
}
