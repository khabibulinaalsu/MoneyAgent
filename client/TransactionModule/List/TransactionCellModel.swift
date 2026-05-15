import UIKit

struct TransactionCellModel: Identifiable {
    let id: UUID
    let title: String
    let category: CategoryUIModel
    let details: TransactionCellDetails
}

enum TransactionCellDetails {
    case operation(amount: TransactionAmountUIModel)
    case transfer(
        sourceAssetName: String,
        sourceAmount: TransactionAmountUIModel,
        destinationAssetName: String,
        destinationAmount: TransactionAmountUIModel
    )
}

struct TransactionAmountUIModel: Equatable {
    let text: String
    let minorUnits: Int64
    
    var color: UIColor {
        if minorUnits < 0 {
            return .systemRed
        }
        
        if minorUnits > 0 {
            return .systemGreen
        }
        
        return .label
    }
}

struct TransactionListSection {
    let title: String
    let cells: [TransactionCellModel]
}

extension TransactionCellModel {
    init(
        transaction: Transaction,
        category: Category,
        sourceAssetName: String = "Ассет",
        destinationAssetName: String = "Ассет"
    ) {
        self.id = transaction.id
        self.title = transaction.title
        self.category = CategoryUIModel(category: category)
        
        switch transaction.type {
        case .operation:
            self.details = .operation(
                amount: TransactionAmountUIModel(cash: transaction.cash)
            )
        case .transfer(_, let destinationCash):
            self.details = .transfer(
                sourceAssetName: sourceAssetName,
                sourceAmount: TransactionAmountUIModel(cash: transaction.cash),
                destinationAssetName: destinationAssetName,
                destinationAmount: TransactionAmountUIModel(cash: destinationCash)
            )
        }
    }
}

extension TransactionAmountUIModel {
    init(cash: Cash) {
        self.text = Self.makeText(for: cash)
        self.minorUnits = cash.minorUnits
    }
    
    private static func makeText(for cash: Cash) -> String {
        let sign = cash.minorUnits > 0 ? "+" : cash.minorUnits < 0 ? "-" : ""
        
        return abs(cash.decimalValue).formattedCurrencyAmount(
            currency: cash.currency,
            sign: sign
        )
    }
}
