import Foundation

struct TransactionDetailModel: Identifiable {
    let id: UUID
    let dateText: String
    let category: CategoryUIModel
    let title: String
    let amountDetails: TransactionDetailAmountDetails
    let metadataRows: [TransactionDetailMetadataRow]
    let isIncludedInAnalytics: Bool
}

enum TransactionDetailAmountDetails {
    case operation(String)
    case transfer(source: String, destination: String)
}

struct TransactionDetailMetadataRow {
    let title: String
    let value: String
}

extension TransactionDetailModel {
    init(data: TransactionDetailData) {
        self.init(
            transaction: data.transaction,
            category: data.category,
            sourceAsset: data.sourceAsset,
            destinationAsset: data.destinationAsset
        )
    }
    
    init(
        transaction: Transaction,
        category: Category?,
        sourceAsset: Asset?,
        destinationAsset: Asset?
    ) {
        let category = category ?? Category(
            id: transaction.categoryID,
            name: "Без категории",
            iconName: "questionmark.circle",
            colorHEX: "#8E8E93"
        )
        
        self.id = transaction.id
        self.dateText = transaction.transactionDate.toString()
        self.category = CategoryUIModel(category: category)
        self.title = transaction.title
        self.amountDetails = Self.makeAmountDetails(transaction: transaction)
        self.isIncludedInAnalytics = !transaction.isHidden
        self.metadataRows = Self.makeMetadataRows(
            transaction: transaction,
            category: category,
            sourceAsset: sourceAsset,
            destinationAsset: destinationAsset
        )
    }
    
    private static func makeAmountDetails(transaction: Transaction) -> TransactionDetailAmountDetails {
        switch transaction.type {
        case .operation:
            return .operation(makeAmountText(for: transaction.cash))
        case .transfer(_, let destinationCash):
            return .transfer(
                source: makeAmountText(for: transaction.cash),
                destination: makeAmountText(for: destinationCash)
            )
        }
    }
    
    private static func makeMetadataRows(
        transaction: Transaction,
        category: Category,
        sourceAsset: Asset?,
        destinationAsset: Asset?
    ) -> [TransactionDetailMetadataRow] {
        var rows: [TransactionDetailMetadataRow] = []
        
        switch transaction.type {
        case .operation:
            rows.append(TransactionDetailMetadataRow(
                title: "Ассет",
                value: sourceAsset?.name ?? "Ассет"
            ))
        case .transfer:
            rows.append(TransactionDetailMetadataRow(
                title: "Из ассета",
                value: sourceAsset?.name ?? "Ассет"
            ))
            rows.append(TransactionDetailMetadataRow(
                title: "В ассет",
                value: destinationAsset?.name ?? "Ассет"
            ))
        }
        
        rows.append(TransactionDetailMetadataRow(title: "Категория", value: category.name))
        rows.append(TransactionDetailMetadataRow(
            title: "Комментарий",
            value: transaction.note.isEmpty ? "Нет" : transaction.note
        ))
        
        return rows
    }
    
    private static func makeAmountText(for cash: Cash) -> String {
        let sign = cash.minorUnits > 0 ? "+" : cash.minorUnits < 0 ? "-" : ""
        
        return abs(cash.decimalValue).formattedCurrencyAmount(
            currency: cash.currency,
            sign: sign
        )
    }
}
