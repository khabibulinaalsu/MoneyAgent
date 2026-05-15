import CloudKit
import Foundation

protocol ProfileAvatarLoading {
    func loadAvatarData() async -> Data?
}

final class CloudKitProfileAvatarLoader: ProfileAvatarLoading {
    private let injectedContainer: CKContainer?
    private let avatarFieldNames = ["avatar", "profile", "profileImage"]
    
    init(container: CKContainer? = nil) {
        self.injectedContainer = container
    }
    
    func loadAvatarData() async -> Data? {
        let container = injectedContainer ?? CKContainer.default()
        
        do {
            let recordID = try await fetchUserRecordID(container: container)
            let record = try await fetchRecord(with: recordID, container: container)
            
            for fieldName in avatarFieldNames {
                if let data = record[fieldName] as? Data, !data.isEmpty {
                    return data
                }
                
                guard let asset = record[fieldName] as? CKAsset,
                      let fileURL = asset.fileURL,
                      let data = try? Data(contentsOf: fileURL),
                      !data.isEmpty else {
                    continue
                }
                
                return data
            }
        } catch {
            return nil
        }
        
        return nil
    }
    
    private func fetchUserRecordID(container: CKContainer) async throws -> CKRecord.ID {
        try await withCheckedThrowingContinuation { continuation in
            container.fetchUserRecordID { recordID, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let recordID else {
                    continuation.resume(throwing: CKError(.unknownItem))
                    return
                }
                
                continuation.resume(returning: recordID)
            }
        }
    }
    
    private func fetchRecord(with recordID: CKRecord.ID, container: CKContainer) async throws -> CKRecord {
        try await withCheckedThrowingContinuation { continuation in
            container.publicCloudDatabase.fetch(withRecordID: recordID) { record, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let record else {
                    continuation.resume(throwing: CKError(.unknownItem))
                    return
                }
                
                continuation.resume(returning: record)
            }
        }
    }
}
