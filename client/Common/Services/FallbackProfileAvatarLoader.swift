import Foundation

final class FallbackProfileAvatarLoader: ProfileAvatarStoring {
    func loadAvatarData() async -> Data? {
        nil
    }
    
    func saveAvatarData(_ data: Data) -> Bool {
        false
    }
    
    func deleteAvatarData() -> Bool {
        false
    }
}
