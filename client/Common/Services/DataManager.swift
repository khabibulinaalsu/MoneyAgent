import Foundation
import SwiftData

enum DataManagerError: Error {
    case alreadyExists
    case notFound
}

actor DataManager: ModelActor {
    nonisolated let modelExecutor: any ModelExecutor
    nonisolated let modelContainer: ModelContainer
    
    init(isStoredInMemoryOnly: Bool = false) throws {
        let schema = Schema([
            TransactionEntity.self,
            AssetEntity.self,
            CategoryEntity.self,
            RegularCashFlowEntity.self,
            MessageEntity.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: isStoredInMemoryOnly,
            cloudKitDatabase: .none
        )
        
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container)
        
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.modelContainer = container
    }
    
    init(container: ModelContainer) {
        let context = ModelContext(container)
        
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.modelContainer = container
    }
}

// MARK: - Transactions
extension DataManager {
    func createTransaction(_ transaction: Transaction) throws {
        guard try transactionEntity(id: transaction.id) == nil else {
            throw DataManagerError.alreadyExists
        }
        
        try applyTransactionAssetChanges(previous: nil, next: transaction)
        modelContext.insert(TransactionEntity(transaction: transaction))
        try save()
    }
    
    func fetchTransactions(includeHidden: Bool = false) throws -> [Transaction] {
        let entities = try modelContext.fetch(FetchDescriptor<TransactionEntity>())
        
        return entities
            .compactMap { $0.toDomain() }
            .filter { includeHidden || !$0.isHidden }
            .sorted { $0.transactionDate > $1.transactionDate }
    }
    
    func transaction(id: UUID) throws -> Transaction? {
        try transactionEntity(id: id)?.toDomain()
    }
    
    func updateTransaction(_ transaction: Transaction) throws {
        guard let existingEntity = try transactionEntity(id: transaction.id) else {
            throw DataManagerError.notFound
        }
        guard let existingTransaction = existingEntity.toDomain() else {
            throw DataManagerError.notFound
        }
        
        try applyTransactionAssetChanges(previous: existingTransaction, next: transaction)
        modelContext.delete(existingEntity)
        modelContext.insert(TransactionEntity(transaction: transaction))
        try save()
    }
    
    func deleteTransaction(id: UUID) throws {
        guard let entity = try transactionEntity(id: id) else {
            throw DataManagerError.notFound
        }
        guard let transaction = entity.toDomain() else {
            throw DataManagerError.notFound
        }
        
        try applyTransactionAssetChanges(previous: transaction, next: nil)
        modelContext.delete(entity)
        try save()
    }
    
    func deleteAllTransactions() throws {
        let entities = try modelContext.fetch(FetchDescriptor<TransactionEntity>())
        entities.forEach(modelContext.delete)
        try save()
    }
}

// MARK: - Assets
extension DataManager {
    func createAsset(_ asset: Asset) throws {
        guard try assetEntity(id: asset.id) == nil else {
            throw DataManagerError.alreadyExists
        }
        
        modelContext.insert(AssetEntity(asset: asset))
        try save()
    }
    
    func fetchAssets() throws -> [Asset] {
        let entities = try modelContext.fetch(FetchDescriptor<AssetEntity>())
        
        return entities
            .compactMap { $0.toDomain() }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    func asset(id: UUID) throws -> Asset? {
        try assetEntity(id: id)?.toDomain()
    }
    
    func updateAsset(_ asset: Asset) throws {
        guard let existingEntity = try assetEntity(id: asset.id) else {
            throw DataManagerError.notFound
        }
        
        modelContext.delete(existingEntity)
        try save()
        
        modelContext.insert(AssetEntity(asset: asset))
        try save()
    }
    
    func deleteAsset(id: UUID) throws {
        guard let entity = try assetEntity(id: id) else {
            throw DataManagerError.notFound
        }
        
        modelContext.delete(entity)
        try save()
    }
    
    func deleteAllAssets() throws {
        let entities = try modelContext.fetch(FetchDescriptor<AssetEntity>())
        entities.forEach(modelContext.delete)
        try save()
    }
}

// MARK: - Categories
extension DataManager {
    func createCategory(_ category: Category) throws {
        guard try categoryEntity(id: category.id) == nil else {
            throw DataManagerError.alreadyExists
        }
        
        modelContext.insert(CategoryEntity(category: category))
        try save()
    }
    
    func fetchCategories() throws -> [Category] {
        let entities = try modelContext.fetch(FetchDescriptor<CategoryEntity>())
        
        return entities
            .map { $0.toDomain() }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    func category(id: UUID) throws -> Category? {
        try categoryEntity(id: id)?.toDomain()
    }
    
    func updateCategory(_ category: Category) throws {
        guard let existingEntity = try categoryEntity(id: category.id) else {
            throw DataManagerError.notFound
        }
        
        modelContext.delete(existingEntity)
        try save()
        
        modelContext.insert(CategoryEntity(category: category))
        try save()
    }
    
    func deleteCategory(id: UUID) throws {
        guard let entity = try categoryEntity(id: id) else {
            throw DataManagerError.notFound
        }
        
        modelContext.delete(entity)
        try save()
    }
    
    func deleteAllCategories() throws {
        let entities = try modelContext.fetch(FetchDescriptor<CategoryEntity>())
        entities.forEach(modelContext.delete)
        try save()
    }
}

// MARK: - Messages
extension DataManager {
    func createMessage(_ message: Message) throws {
        guard try messageEntity(id: message.id) == nil else {
            throw DataManagerError.alreadyExists
        }
        
        modelContext.insert(MessageEntity(message: message))
        try save()
    }
    
    func fetchMessages() throws -> [Message] {
        let entities = try modelContext.fetch(FetchDescriptor<MessageEntity>())
        
        return entities
            .compactMap { $0.toDomain() }
            .sorted { $0.date < $1.date }
    }

    func deleteAllMessages() throws {
        let entities = try modelContext.fetch(FetchDescriptor<MessageEntity>())
        entities.forEach(modelContext.delete)
        try save()
    }
}

// MARK: - Maintenance
extension DataManager {
    func deleteAllData() throws {
        try deleteAllTransactions()
        try deleteAllCategories()
        try deleteAllAssets()
        try deleteAllMessages()
    }
}

private extension DataManager {
    struct AssetImpact {
        let assetID: UUID
        let cashDelta: Cash
    }

    func applyTransactionAssetChanges(previous: Transaction?, next: Transaction?) throws {
        var deltasByAssetID: [UUID: Cash] = [:]

        func accumulate(delta: Cash, for assetID: UUID) throws {
            if let currentDelta = deltasByAssetID[assetID] {
                guard currentDelta.currency == delta.currency else {
                    throw DataManagerError.notFound
                }
                deltasByAssetID[assetID] = Cash(
                    minor: currentDelta.minorUnits + delta.minorUnits,
                    currency: currentDelta.currency
                )
                return
            }

            deltasByAssetID[assetID] = delta
        }

        if let previous {
            for impact in assetImpacts(for: previous) {
                try accumulate(delta: -impact.cashDelta, for: impact.assetID)
            }
        }

        if let next {
            for impact in assetImpacts(for: next) {
                try accumulate(delta: impact.cashDelta, for: impact.assetID)
            }
        }

        let previousImpacts = try impactsByAssetID(for: previous)
        let nextImpacts = try impactsByAssetID(for: next)
        let allAssetIDs = Set(deltasByAssetID.keys)
            .union(previousImpacts.keys)
            .union(nextImpacts.keys)

        guard !allAssetIDs.isEmpty else {
            return
        }

        let historyTransactionID = next?.id ?? previous?.id
        let historyDate = next?.transactionDate ?? previous?.transactionDate ?? Date()

        for assetID in allAssetIDs {
            guard var asset = try asset(id: assetID) else {
                throw DataManagerError.notFound
            }

            if let delta = deltasByAssetID[assetID], delta.minorUnits != 0 {
                guard apply(delta: delta, to: &asset) != nil else {
                    throw DataManagerError.notFound
                }
            }

            syncPriceHistoryPoint(
                for: &asset,
                transactionID: historyTransactionID,
                date: historyDate,
                previousImpact: previousImpacts[assetID],
                nextImpact: nextImpacts[assetID]
            )
            try replaceAssetEntity(with: asset)
        }
    }

    func assetImpacts(for transaction: Transaction) -> [AssetImpact] {
        switch transaction.type {
        case .operation:
            return [AssetImpact(assetID: transaction.assetID, cashDelta: transaction.cash)]
        case .transfer(let destinationAssetID, let destinationCash):
            return [
                AssetImpact(assetID: transaction.assetID, cashDelta: transaction.cash),
                AssetImpact(assetID: destinationAssetID, cashDelta: destinationCash)
            ]
        }
    }

    func apply(delta: Cash, to asset: inout Asset) -> Cash? {
        switch asset.kind {
        case .cash(var details):
            details.balance = details.balance + delta
            asset.kind = .cash(details)
            return details.balance
        case .bankAccount(var details):
            details.balance = details.balance + delta
            asset.kind = .bankAccount(details)
            return details.balance
        case .deposit(var details):
            details.currentBalance = details.currentBalance + delta
            asset.kind = .deposit(details)
            return details.currentBalance
        case .loan(var details):
            details.remainingDebt = details.remainingDebt - delta
            asset.kind = .loan(details)
            return -details.remainingDebt
        case .property(var details):
            details.estimatedValue = details.estimatedValue + delta
            asset.kind = .property(details)
            return details.estimatedValue
        case .cryptoWallet(var details):
            details.estimatedValue = details.estimatedValue + delta
            asset.kind = .cryptoWallet(details)
            return details.estimatedValue
        case .custom(var details):
            details.estimatedValue = details.estimatedValue + delta
            asset.kind = .custom(details)
            return details.estimatedValue
        case .job, .subscription:
            return nil
        }
    }

    func impactsByAssetID(for transaction: Transaction?) throws -> [UUID: Cash] {
        guard let transaction else {
            return [:]
        }

        var result: [UUID: Cash] = [:]
        for impact in assetImpacts(for: transaction) {
            if let existing = result[impact.assetID] {
                guard existing.currency == impact.cashDelta.currency else {
                    throw DataManagerError.notFound
                }
                result[impact.assetID] = Cash(
                    minor: existing.minorUnits + impact.cashDelta.minorUnits,
                    currency: existing.currency
                )
            } else {
                result[impact.assetID] = impact.cashDelta
            }
        }

        return result
    }

    func syncPriceHistoryPoint(
        for asset: inout Asset,
        transactionID: UUID?,
        date: Date,
        previousImpact: Cash?,
        nextImpact: Cash?
    ) {
        switch (previousImpact, nextImpact) {
        case (_, .none):
            removePriceHistoryPoints(for: &asset, transactionID: transactionID)
        case (.none, .some(let nextImpact)):
            asset.priceHistory.append(
                AssetPriceHistoryPoint(
                    date: date,
                    priceDelta: nextImpact,
                    transactionID: transactionID
                )
            )
        case (.some, .some(let nextImpact)):
            let updatedPoint = AssetPriceHistoryPoint(
                date: date,
                priceDelta: nextImpact,
                transactionID: transactionID
            )

            if let index = priceHistoryPointIndex(in: asset, transactionID: transactionID) {
                asset.priceHistory[index] = updatedPoint
            } else {
                asset.priceHistory.append(updatedPoint)
            }
        }

        asset.priceHistory.sort { $0.date < $1.date }
    }

    func removePriceHistoryPoints(for asset: inout Asset, transactionID: UUID?) {
        guard let transactionID else {
            return
        }

        asset.priceHistory.removeAll { $0.transactionID == transactionID }
    }

    func priceHistoryPointIndex(in asset: Asset, transactionID: UUID?) -> Int? {
        guard let transactionID else {
            return nil
        }

        return asset.priceHistory.firstIndex { $0.transactionID == transactionID }
    }

    func replaceAssetEntity(with asset: Asset) throws {
        guard let existingEntity = try assetEntity(id: asset.id) else {
            throw DataManagerError.notFound
        }

        modelContext.delete(existingEntity)
        modelContext.insert(AssetEntity(asset: asset))
    }

    func save() throws {
        guard modelContext.hasChanges else { return }
        try modelContext.save()
    }
    
    func transactionEntity(id: UUID) throws -> TransactionEntity? {
        try modelContext.fetch(FetchDescriptor<TransactionEntity>())
            .first { $0.id == id }
    }
    
    func assetEntity(id: UUID) throws -> AssetEntity? {
        try modelContext.fetch(FetchDescriptor<AssetEntity>())
            .first { $0.id == id }
    }
    
    func categoryEntity(id: UUID) throws -> CategoryEntity? {
        try modelContext.fetch(FetchDescriptor<CategoryEntity>())
            .first { $0.id == id }
    }
    
    func messageEntity(id: UUID) throws -> MessageEntity? {
        try modelContext.fetch(FetchDescriptor<MessageEntity>())
            .first { $0.id == id }
    }
}
