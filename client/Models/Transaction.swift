import Foundation


struct Transaction: Encodable, Identifiable {
    let id: UUID
    let title: String
    let note: String
    let cash: Cash
    let categoryID: UUID
    let tags: [UUID]
    let transactionDate: Date
    let assetID: UUID
    let type: TransactionType

    let createdAt: Date
    let updatedAt: Date
    let source: TransactionSource
    
    let isHidden: Bool
}

enum TransactionType: Encodable {
    case operation
    case transfer(destiationAssetID: UUID, destiationCash: Cash)
}

enum TransactionSource: String, Encodable {
    case manual
    case scan
    case automation
    case bankSync
}
