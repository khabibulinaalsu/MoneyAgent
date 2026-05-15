import Foundation
import SwiftData

@Model
final class TransactionEntity {
    enum TransactionTypeRawValue: String {
        case operation
        case transfer
    }
    
    @Attribute(.unique) var id: UUID
    var title: String
    var note: String
    var cashMinorUnits: Int64
    var cashCurrencyRawValue: String
    var categoryID: UUID
    var tagIDs: [UUID]
    var transactionDate: Date
    var assetID: UUID
    var typeRawValue: String
    var destinationAssetID: UUID?
    var destinationCashMinorUnits: Int64?
    var destinationCashCurrencyRawValue: String?
    var createdAt: Date
    var updatedAt: Date
    var sourceRawValue: String
    var isHidden: Bool
    
    init(
        id: UUID,
        title: String,
        note: String,
        cashMinorUnits: Int64,
        cashCurrencyRawValue: String,
        categoryID: UUID,
        tagIDs: [UUID],
        transactionDate: Date,
        assetID: UUID,
        typeRawValue: String,
        destinationAssetID: UUID? = nil,
        destinationCashMinorUnits: Int64? = nil,
        destinationCashCurrencyRawValue: String? = nil,
        createdAt: Date,
        updatedAt: Date,
        sourceRawValue: String,
        isHidden: Bool
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.cashMinorUnits = cashMinorUnits
        self.cashCurrencyRawValue = cashCurrencyRawValue
        self.categoryID = categoryID
        self.tagIDs = tagIDs
        self.transactionDate = transactionDate
        self.assetID = assetID
        self.typeRawValue = typeRawValue
        self.destinationAssetID = destinationAssetID
        self.destinationCashMinorUnits = destinationCashMinorUnits
        self.destinationCashCurrencyRawValue = destinationCashCurrencyRawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sourceRawValue = sourceRawValue
        self.isHidden = isHidden
    }
    
    convenience init(transaction: Transaction) {
        let destinationDetails: (assetID: UUID?, cash: Cash?)
        
        switch transaction.type {
        case .operation:
            destinationDetails = (nil, nil)
        case .transfer(let destinationAssetID, let destinationCash):
            destinationDetails = (destinationAssetID, destinationCash)
        }
        
        self.init(
            id: transaction.id,
            title: transaction.title,
            note: transaction.note,
            cashMinorUnits: transaction.cash.minorUnits,
            cashCurrencyRawValue: transaction.cash.currency.rawValue,
            categoryID: transaction.categoryID,
            tagIDs: transaction.tags,
            transactionDate: transaction.transactionDate,
            assetID: transaction.assetID,
            typeRawValue: Self.rawValue(for: transaction.type),
            destinationAssetID: destinationDetails.assetID,
            destinationCashMinorUnits: destinationDetails.cash?.minorUnits,
            destinationCashCurrencyRawValue: destinationDetails.cash?.currency.rawValue,
            createdAt: transaction.createdAt,
            updatedAt: transaction.updatedAt,
            sourceRawValue: transaction.source.rawValue,
            isHidden: transaction.isHidden
        )
    }
    
    func toDomain() -> Transaction? {
        guard
            let cashCurrency = Currency(rawValue: cashCurrencyRawValue),
            let source = TransactionSource(rawValue: sourceRawValue),
            let type = makeTransactionType()
        else {
            return nil
        }
        
        return Transaction(
            id: id,
            title: title,
            note: note,
            cash: Cash(minor: cashMinorUnits, currency: cashCurrency),
            categoryID: categoryID,
            tags: tagIDs,
            transactionDate: transactionDate,
            assetID: assetID,
            type: type,
            createdAt: createdAt,
            updatedAt: updatedAt,
            source: source,
            isHidden: isHidden
        )
    }
    
    private static func rawValue(for type: TransactionType) -> String {
        switch type {
        case .operation:
            return TransactionTypeRawValue.operation.rawValue
        case .transfer:
            return TransactionTypeRawValue.transfer.rawValue
        }
    }
    
    private func makeTransactionType() -> TransactionType? {
        guard let type = TransactionTypeRawValue(rawValue: typeRawValue) else {
            return nil
        }
        
        switch type {
        case .operation:
            return .operation
        case .transfer:
            guard
                let destinationAssetID,
                let destinationCashMinorUnits,
                let destinationCashCurrencyRawValue,
                let destinationCurrency = Currency(rawValue: destinationCashCurrencyRawValue)
            else {
                return nil
            }
            
            return .transfer(
                destiationAssetID: destinationAssetID,
                destiationCash: Cash(minor: destinationCashMinorUnits, currency: destinationCurrency)
            )
        }
    }
}
