import Foundation

protocol TransactionQRCodeParsing {
    func makeScannedCodeModel(
        from payload: String,
        transactions: [Transaction],
        assets: [Asset],
        categories: [Category]
    ) -> TransactionAddScannedCodeModel
}

struct TransactionQRCodeService: TransactionQRCodeParsing {
    func makeScannedCodeModel(
        from payload: String,
        transactions: [Transaction],
        assets: [Asset],
        categories: [Category]
    ) -> TransactionAddScannedCodeModel {
        let fields = parseFields(from: payload)
        let title = makeTitle(fields: fields)
        let mode = makeMode(fields: fields)
        let amountText = makeAmountText(fields: fields)
        let date = makeDate(fields: fields)
        
        let predictedTransaction = predictTransaction(
            title: title,
            mode: mode,
            transactions: transactions,
            assets: assets,
            categories: categories
        )
        
        let sourceAssetID = makeAssetID(
            fields: fields,
            predictedTransaction: predictedTransaction,
            assets: assets
        )
        let categoryID = makeCategoryID(
            fields: fields,
            predictedTransaction: predictedTransaction,
            categories: categories
        )
        
        return TransactionAddScannedCodeModel(
            titleText: title ?? makeFallbackTitle(mode: mode),
            amountText: amountText,
            mode: mode,
            sourceAssetID: sourceAssetID,
            categoryID: categoryID,
            date: date,
            noteText: makeNote(payload: payload, fields: fields)
        )
    }
    
    private func parseFields(from payload: String) -> [String: String] {
        let query = URLComponents(string: payload)?.query ?? payload
        var fields: [String: String] = [:]
        
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else {
                continue
            }
            
            let key = decode(String(parts[0])).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = decode(String(parts[1])).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, !value.isEmpty else {
                continue
            }
            
            fields[key] = value
        }
        
        return fields
    }
    
    private func decode(_ text: String) -> String {
        text
            .replacingOccurrences(of: "+", with: " ")
            .removingPercentEncoding ?? text
    }
    
    private func makeTitle(fields: [String: String]) -> String? {
        value(
            in: fields,
            keys: [
                "title", "name", "merchant", "merchantname", "seller", "store",
                "shop", "retailer", "payee", "org", "organization", "company"
            ]
        )
    }
    
    private func makeFallbackTitle(mode: TransactionAddMode?) -> String {
        switch mode {
        case .income:
            return "Возврат по чеку"
        default:
            return "Покупка по чеку"
        }
    }
    
    private func makeMode(fields: [String: String]) -> TransactionAddMode? {
        guard let rawValue = value(in: fields, keys: ["n", "operation", "operationtype", "type", "kind"]) else {
            return nil
        }
        
        let normalizedValue = normalize(rawValue)
        if ["2", "3"].contains(normalizedValue)
            || normalizedValue.contains("income")
            || normalizedValue.contains("refund")
            || normalizedValue.contains("return")
            || normalizedValue.contains("vozvrat")
            || normalizedValue.contains("возврат") {
            return .income
        }
        
        if normalizedValue == "1"
            || normalizedValue == "4"
            || normalizedValue.contains("expense")
            || normalizedValue.contains("outcome")
            || normalizedValue.contains("purchase")
            || normalizedValue.contains("расход")
            || normalizedValue.contains("приход")
            || normalizedValue.contains("покуп") {
            return .expense
        }
        
        return nil
    }
    
    private func makeAmountText(fields: [String: String]) -> String? {
        guard let rawValue = value(in: fields, keys: ["s", "sum", "amount", "total", "price"]) else {
            return nil
        }
        
        let normalizedValue = rawValue
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .filter { $0.isNumber || $0 == "." }
        
        guard Decimal(string: normalizedValue, locale: Locale(identifier: "en_US_POSIX")) != nil else {
            return nil
        }
        
        return normalizedValue
    }
    
    private func makeDate(fields: [String: String]) -> Date? {
        guard let rawValue = value(in: fields, keys: ["t", "date", "datetime", "time", "createdat"]) else {
            return nil
        }

        return Date.parseQRDate(from: rawValue)
    }
    
    private func predictTransaction(
        title: String?,
        mode: TransactionAddMode?,
        transactions: [Transaction],
        assets: [Asset],
        categories: [Category]
    ) -> Transaction? {
        let availableAssetIDs = Set(assets.map(\.id))
        let availableCategoryIDs = Set(categories.map(\.id))
        let supportedTransactions = transactions.filter {
            !$0.isHidden
                && availableAssetIDs.contains($0.assetID)
                && availableCategoryIDs.contains($0.categoryID)
                && (mode == nil || transactionMode($0) == mode)
        }
        
        guard let title, normalize(title).count >= 2 else {
            return supportedTransactions.first
        }
        
        let normalizedTitle = normalize(title)
        
        return supportedTransactions
            .compactMap { transaction -> (transaction: Transaction, score: Int)? in
                let transactionTitle = normalize(transaction.title)
                let score: Int
                if transactionTitle == normalizedTitle {
                    score = 100
                } else if transactionTitle.contains(normalizedTitle) || normalizedTitle.contains(transactionTitle) {
                    score = 60
                } else {
                    score = 0
                }
                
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
            .first?
            .transaction
    }
    
    private func transactionMode(_ transaction: Transaction) -> TransactionAddMode {
        switch transaction.type {
        case .operation:
            return transaction.cash.minorUnits > 0 ? .income : .expense
        case .transfer:
            return .transfer
        }
    }
    
    private func makeAssetID(
        fields: [String: String],
        predictedTransaction: Transaction?,
        assets: [Asset]
    ) -> UUID? {
        if let hint = value(in: fields, keys: ["asset", "card", "account", "source", "bank"]),
           let asset = assets.first(where: { normalize(hint).contains(normalize($0.name)) || normalize($0.name).contains(normalize(hint)) }) {
            return asset.id
        }
        
        return predictedTransaction?.assetID
    }
    
    private func makeCategoryID(
        fields: [String: String],
        predictedTransaction: Transaction?,
        categories: [Category]
    ) -> UUID? {
        if let hint = value(in: fields, keys: ["category", "mcc", "tag"]),
           let category = categories.first(where: { normalize(hint).contains(normalize($0.name)) || normalize($0.name).contains(normalize(hint)) }) {
            return category.id
        }
        
        return predictedTransaction?.categoryID
    }
    
    private func makeNote(payload: String, fields: [String: String]) -> String {
        guard !fields.isEmpty else {
            return "Сканированный код: \(payload)"
        }
        
        let fiscalParts = [
            value(in: fields, keys: ["fn"]).map { "ФН: \($0)" },
            value(in: fields, keys: ["i", "fd"]).map { "ФД: \($0)" },
            value(in: fields, keys: ["fp", "fpd"]).map { "ФП: \($0)" }
        ].compactMap { $0 }
        
        guard !fiscalParts.isEmpty else {
            return "Сканированный код: \(payload)"
        }
        
        return "QR-чек. \(fiscalParts.joined(separator: ", "))\nСканированный код: \(payload)"
    }
    
    private func value(in fields: [String: String], keys: [String]) -> String? {
        for key in keys {
            if let value = fields[key.lowercased()] {
                return value
            }
        }
        
        return nil
    }
    
    private func normalize(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .replacingOccurrences(of: "ё", with: "е")
            .lowercased()
    }
}
