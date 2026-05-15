import Foundation

struct Asset: Identifiable, Encodable {
    let id: UUID
    var state: AssetState
    
    var name: String
    var iconName: String?
    var kind: AssetKind
    var section: AssetSection
    var valuationCurrency: Currency
    var regularCashflows: [RegularCashflow]
    var canAddManualTransaction: Bool
    var includeInNetWorth: Bool
    var priceHistory: [AssetPriceHistoryPoint]

    init(
        id: UUID,
        state: AssetState,
        name: String,
        iconName: String?,
        kind: AssetKind,
        valuationCurrency: Currency,
        regularCashflows: [RegularCashflow],
        canAddManualTransaction: Bool,
        includeInNetWorth: Bool,
        priceHistory: [AssetPriceHistoryPoint] = [],
        section: AssetSection? = nil
    ) {
        self.id = id
        self.state = state
        self.name = name
        self.iconName = iconName
        self.kind = kind
        self.section = section ?? AssetSection.defaultSection(for: kind)
        self.valuationCurrency = valuationCurrency
        self.regularCashflows = regularCashflows
        self.canAddManualTransaction = canAddManualTransaction
        self.includeInNetWorth = includeInNetWorth
        self.priceHistory = priceHistory
    }

    func currentValue() async -> Cash? {
        switch kind {
        case .cash(let details):
            return details.balance
        case .bankAccount(let details):
            return details.balance
        case .deposit(let details):
            return details.currentBalance
        case .loan(let details):
            return -details.remainingDebt
        case .property(let details):
            return details.estimatedValue
        case .cryptoWallet(let details):
            return details.estimatedValue
        case .custom(let details):
            return details.estimatedValue
        default: return nil
        }
    }
    
    func generateTransactions(from: Date, to: Date) async -> [Transaction] {
        guard state == .active else { return [] }
        
        let regularTransactions = regularCashflows.flatMap { cashflow in
            cashflow.generateTransactions(assetId: id, from: from, to: to)
        }
        return regularTransactions
    }
    
    var isLiquid: Bool {
        switch kind {
        case .cash, .bankAccount, .cryptoWallet:
            return true
        case .deposit(let details):
            return details.isLiquid
        case .custom(let details):
            return details.isLiquid
        default:
            return false
        }
    }
    
    var isActive: Bool {
        state == .active
    }
    
    var isIncludedInNetWorth: Bool {
        state == .active && includeInNetWorth
    }
}

struct AssetPriceHistoryPoint: Codable, Equatable {
    let date: Date
    let priceDelta: Cash
    let transactionID: UUID?

    private enum CodingKeys: String, CodingKey {
        case date
        case priceDeltaMinorUnits
        case priceDeltaCurrencyRawValue
        case transactionID
    }

    init(date: Date, priceDelta: Cash, transactionID: UUID? = nil) {
        self.date = date
        self.priceDelta = priceDelta
        self.transactionID = transactionID
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let date = try container.decode(Date.self, forKey: .date)
        let minorUnits = try container.decode(Int64.self, forKey: .priceDeltaMinorUnits)
        let rawValue = try container.decode(String.self, forKey: .priceDeltaCurrencyRawValue)
        let currency = Currency(rawValue: rawValue) ?? .rub
        let transactionID = try container.decodeIfPresent(UUID.self, forKey: .transactionID)

        self.init(
            date: date,
            priceDelta: Cash(minor: minorUnits, currency: currency),
            transactionID: transactionID
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(date, forKey: .date)
        try container.encode(priceDelta.minorUnits, forKey: .priceDeltaMinorUnits)
        try container.encode(priceDelta.currency.rawValue, forKey: .priceDeltaCurrencyRawValue)
        try container.encodeIfPresent(transactionID, forKey: .transactionID)
    }
}


enum AssetState: Codable, Equatable {
    case active
    case archived
    case deleted
}

enum AssetSection: String, Codable, CaseIterable {
    case money
    case debts
    case property
    case incomeSources
    case other

    var title: String {
        switch self {
        case .money:
            return "Деньги"
        case .debts:
            return "Долги"
        case .property:
            return "Имущество"
        case .incomeSources:
            return "Источники дохода"
        case .other:
            return "Остальное"
        }
    }

    var sortIndex: Int {
        switch self {
        case .money:
            return 0
        case .debts:
            return 1
        case .property:
            return 2
        case .incomeSources:
            return 3
        case .other:
            return 4
        }
    }

    static func defaultSection(for kind: AssetKind) -> AssetSection {
        switch kind {
        case .cash, .bankAccount, .deposit, .cryptoWallet:
            return .money
        case .loan:
            return .debts
        case .property:
            return .property
        case .job:
            return .incomeSources
        case .subscription, .custom:
            return .other
        }
    }
}
