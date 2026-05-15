import Foundation

protocol TransactionAutocompleting {
    func autocomplete(
        titleQuery: String,
        transactions: [Transaction],
        assets: [Asset],
        categories: [Category]
    ) -> TransactionAddAutocompleteModel?
}

struct TransactionAutocompleteService: TransactionAutocompleting {
    func autocomplete(
        titleQuery: String,
        transactions: [Transaction],
        assets: [Asset],
        categories: [Category]
    ) -> TransactionAddAutocompleteModel? {
        let normalizedQuery = normalize(titleQuery)
        guard normalizedQuery.count >= 2 else {
            return nil
        }
        
        let availableAssetIDs = Set(assets.map(\.id))
        let availableCategoryIDs = Set(categories.map(\.id))
        
        return transactions
            .filter { transaction in
                isSupported(
                    transaction,
                    availableAssetIDs: availableAssetIDs,
                    availableCategoryIDs: availableCategoryIDs
                )
            }
            .compactMap { transaction -> (transaction: Transaction, score: Int)? in
                let score = score(transactionTitle: transaction.title, query: normalizedQuery)
                guard score > 0 else {
                    return nil
                }
                return (transaction, score)
            }
            .sorted {
                if $0.score != $1.score {
                    return $0.score > $1.score
                }
                return $0.transaction.transactionDate > $1.transaction.transactionDate
            }
            .first
            .map { makeAutocompleteModel(from: $0.transaction) }
    }
    
    private func isSupported(
        _ transaction: Transaction,
        availableAssetIDs: Set<UUID>,
        availableCategoryIDs: Set<UUID>
    ) -> Bool {
        guard
            !transaction.isHidden,
            availableAssetIDs.contains(transaction.assetID),
            availableCategoryIDs.contains(transaction.categoryID)
        else {
            return false
        }
        
        if case .transfer(let destinationAssetID, _) = transaction.type {
            return availableAssetIDs.contains(destinationAssetID)
        }
        
        return true
    }
    
    private func score(transactionTitle: String, query: String) -> Int {
        let title = normalize(transactionTitle)
        
        if title == query {
            return 100
        }
        
        if title.hasPrefix(query) {
            return 80
        }
        
        if title.contains(query) {
            return 50
        }
        
        return 0
    }
    
    private func makeAutocompleteModel(from transaction: Transaction) -> TransactionAddAutocompleteModel {
        let mode: TransactionAddMode
        let destinationAssetID: UUID?
        let destinationAmountText: String?
        
        switch transaction.type {
        case .operation:
            mode = transaction.cash.minorUnits > 0 ? .income : .expense
            destinationAssetID = nil
            destinationAmountText = nil
        case .transfer(let transactionDestinationAssetID, let destinationCash):
            mode = .transfer
            destinationAssetID = transactionDestinationAssetID
            destinationAmountText = makeAmountInputText(for: destinationCash)
        }
        
        return TransactionAddAutocompleteModel(
            amountText: makeAmountInputText(for: transaction.cash),
            destinationAmountText: destinationAmountText,
            mode: mode,
            sourceAssetID: transaction.assetID,
            destinationAssetID: destinationAssetID,
            categoryID: transaction.categoryID,
            note: transaction.note
        )
    }
    
    private func makeAmountInputText(for cash: Cash) -> String {
        abs(cash.decimalValue).formattedNumber(
            groupingSeparator: "",
            maximumFractionDigits: cash.currency.fractionalDigits
        )
    }
    
    private func normalize(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .replacingOccurrences(of: "ё", with: "е")
            .lowercased()
    }
}
