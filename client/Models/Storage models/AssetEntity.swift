import Foundation
import SwiftData

@Model
final class AssetEntity {
    enum AssetStateRawValue: String {
        case active
        case archived
        case deleted
    }
    
    enum AssetKindRawValue: String {
        case cash
        case bankAccount
        case deposit
        case loan
        case property
        case cryptoWallet
        case job
        case subscription
        case custom
    }
    
    @Attribute(.unique) var id: UUID
    var stateRawValue: String
    var name: String
    var iconName: String?
    var kindRawValue: String
    var sectionRawValue: String?
    var valuationCurrencyRawValue: String
    var canAddManualTransaction: Bool
    var includeInNetWorth: Bool
    var priceHistoryData: Data?
    
    var balanceMinorUnits: Int64?
    var balanceCurrencyRawValue: String?
    var currentBalanceMinorUnits: Int64?
    var currentBalanceCurrencyRawValue: String?
    var initialAmountMinorUnits: Int64?
    var initialAmountCurrencyRawValue: String?
    var initialDebtMinorUnits: Int64?
    var initialDebtCurrencyRawValue: String?
    var remainingDebtMinorUnits: Int64?
    var remainingDebtCurrencyRawValue: String?
    var estimatedValueMinorUnits: Int64?
    var estimatedValueCurrencyRawValue: String?
    
    var bankName: String?
    var accountNumberLastDigits: String?
    var openedAt: Date?
    var maturityDate: Date?
    var annualInterestRateRawValue: String?
    var isLiquid: Bool?
    var lenderName: String?
    var linkedPropertyID: UUID?
    var propertyType: String?
    var address: String?
    var acquiredAt: Date?
    var linkedLoanID: UUID?
    var walletName: String?
    var walletAddress: String?
    var network: String?
    var employerName: String?
    var position: String?
    var serviceName: String?
    var note: String?
    
    @Relationship(deleteRule: .cascade) var regularCashflows: [RegularCashFlowEntity]
    
    init(
        id: UUID,
        stateRawValue: String,
        name: String,
        iconName: String? = nil,
        kindRawValue: String,
        sectionRawValue: String? = nil,
        valuationCurrencyRawValue: String,
        canAddManualTransaction: Bool,
        includeInNetWorth: Bool,
        regularCashflows: [RegularCashFlowEntity] = []
    ) {
        self.id = id
        self.stateRawValue = stateRawValue
        self.name = name
        self.iconName = iconName
        self.kindRawValue = kindRawValue
        self.sectionRawValue = sectionRawValue
        self.valuationCurrencyRawValue = valuationCurrencyRawValue
        self.canAddManualTransaction = canAddManualTransaction
        self.includeInNetWorth = includeInNetWorth
        self.regularCashflows = regularCashflows
    }
    
    convenience init(asset: Asset) {
        self.init(
            id: asset.id,
            stateRawValue: Self.rawValue(for: asset.state),
            name: asset.name,
            iconName: asset.iconName,
            kindRawValue: Self.rawValue(for: asset.kind),
            sectionRawValue: Self.rawValue(for: asset.section),
            valuationCurrencyRawValue: asset.valuationCurrency.rawValue,
            canAddManualTransaction: asset.canAddManualTransaction,
            includeInNetWorth: asset.includeInNetWorth,
            regularCashflows: asset.regularCashflows.map {
                RegularCashFlowEntity(regularCashflow: $0, assetID: asset.id)
            }
        )
        
        applyKindDetails(from: asset.kind)
        priceHistoryData = try? JSONEncoder().encode(asset.priceHistory)
    }
    
    func toDomain() -> Asset? {
        guard
            let state = makeAssetState(),
            let valuationCurrency = Currency(rawValue: valuationCurrencyRawValue),
            let kind = makeAssetKind()
        else {
            return nil
        }
        
        let cashflows = regularCashflows.compactMap { $0.toDomain() }
        guard cashflows.count == regularCashflows.count else {
            return nil
        }
        
        return Asset(
            id: id,
            state: state,
            name: name,
            iconName: iconName,
            kind: kind,
            valuationCurrency: valuationCurrency,
            regularCashflows: cashflows,
            canAddManualTransaction: canAddManualTransaction,
            includeInNetWorth: includeInNetWorth,
            priceHistory: makePriceHistory(),
            section: makeAssetSection(fallbackKind: kind)
        )
    }
    
    private static func rawValue(for state: AssetState) -> String {
        switch state {
        case .active:
            return AssetStateRawValue.active.rawValue
        case .archived:
            return AssetStateRawValue.archived.rawValue
        case .deleted:
            return AssetStateRawValue.deleted.rawValue
        }
    }
    
    private static func rawValue(for kind: AssetKind) -> String {
        switch kind {
        case .cash:
            return AssetKindRawValue.cash.rawValue
        case .bankAccount:
            return AssetKindRawValue.bankAccount.rawValue
        case .deposit:
            return AssetKindRawValue.deposit.rawValue
        case .loan:
            return AssetKindRawValue.loan.rawValue
        case .property:
            return AssetKindRawValue.property.rawValue
        case .cryptoWallet:
            return AssetKindRawValue.cryptoWallet.rawValue
        case .job:
            return AssetKindRawValue.job.rawValue
        case .subscription:
            return AssetKindRawValue.subscription.rawValue
        case .custom:
            return AssetKindRawValue.custom.rawValue
        }
    }

    private static func rawValue(for section: AssetSection) -> String {
        section.rawValue
    }
    
    private func applyKindDetails(from kind: AssetKind) {
        switch kind {
        case .cash(let details):
            setBalance(details.balance)
        case .bankAccount(let details):
            setBalance(details.balance)
            bankName = details.bankName
            accountNumberLastDigits = details.accountNumberLastDigits
        case .deposit(let details):
            setInitialAmount(details.initialAmount)
            setCurrentBalance(details.currentBalance)
            bankName = details.bankName
            openedAt = details.openedAt
            maturityDate = details.maturityDate
            annualInterestRateRawValue = Self.stringValue(for: details.annualInterestRate)
            isLiquid = details.isLiquid
        case .loan(let details):
            setInitialDebt(details.initialDebt)
            setRemainingDebt(details.remainingDebt)
            lenderName = details.lenderName
            annualInterestRateRawValue = Self.stringValue(for: details.annualInterestRate)
            linkedPropertyID = details.linkedPropertyID
        case .property(let details):
            setEstimatedValue(details.estimatedValue)
            propertyType = details.propertyType
            address = details.address
            acquiredAt = details.acquiredAt
            linkedLoanID = details.linkedLoanID
        case .cryptoWallet(let details):
            setEstimatedValue(details.estimatedValue)
            walletName = details.walletName
            walletAddress = details.walletAddress
            network = details.network
        case .job(let details):
            employerName = details.employerName
            position = details.position
        case .subscription(let details):
            serviceName = details.serviceName
        case .custom(let details):
            setEstimatedValue(details.estimatedValue)
            note = details.note
            isLiquid = details.isLiquid
        }
    }
    
    private func makeAssetState() -> AssetState? {
        guard let state = AssetStateRawValue(rawValue: stateRawValue) else {
            return nil
        }
        
        switch state {
        case .active:
            return .active
        case .archived:
            return .archived
        case .deleted:
            return .deleted
        }
    }

    private func makeAssetSection(fallbackKind: AssetKind) -> AssetSection {
        guard
            let sectionRawValue,
            let section = AssetSection(rawValue: sectionRawValue)
        else {
            return AssetSection.defaultSection(for: fallbackKind)
        }

        return section
    }
    
    private func makeAssetKind() -> AssetKind? {
        guard let kind = AssetKindRawValue(rawValue: kindRawValue) else {
            return nil
        }
        
        switch kind {
        case .cash:
            guard let balance = makeCash(minorUnits: balanceMinorUnits, currencyRawValue: balanceCurrencyRawValue) else {
                return nil
            }
            return .cash(CashAssetDetails(balance: balance))
        case .bankAccount:
            guard
                let balance = makeCash(minorUnits: balanceMinorUnits, currencyRawValue: balanceCurrencyRawValue),
                let bankName
            else {
                return nil
            }
            return .bankAccount(BankAccountDetails(
                balance: balance,
                bankName: bankName,
                accountNumberLastDigits: accountNumberLastDigits
            ))
        case .deposit:
            guard
                let initialAmount = makeCash(minorUnits: initialAmountMinorUnits, currencyRawValue: initialAmountCurrencyRawValue),
                let currentBalance = makeCash(minorUnits: currentBalanceMinorUnits, currencyRawValue: currentBalanceCurrencyRawValue),
                let openedAt,
                let annualInterestRateRawValue,
                let annualInterestRate = Decimal(string: annualInterestRateRawValue),
                let isLiquid
            else {
                return nil
            }
            return .deposit(DepositDetails(
                initialAmount: initialAmount,
                currentBalance: currentBalance,
                bankName: bankName,
                openedAt: openedAt,
                maturityDate: maturityDate,
                annualInterestRate: annualInterestRate,
                isLiquid: isLiquid
            ))
        case .loan:
            guard
                let initialDebt = makeCash(minorUnits: initialDebtMinorUnits, currencyRawValue: initialDebtCurrencyRawValue),
                let remainingDebt = makeCash(minorUnits: remainingDebtMinorUnits, currencyRawValue: remainingDebtCurrencyRawValue),
                let annualInterestRateRawValue,
                let annualInterestRate = Decimal(string: annualInterestRateRawValue)
            else {
                return nil
            }
            return .loan(LoanDetails(
                initialDebt: initialDebt,
                remainingDebt: remainingDebt,
                lenderName: lenderName,
                annualInterestRate: annualInterestRate,
                linkedPropertyID: linkedPropertyID
            ))
        case .property:
            guard
                let estimatedValue = makeCash(minorUnits: estimatedValueMinorUnits, currencyRawValue: estimatedValueCurrencyRawValue),
                let propertyType
            else {
                return nil
            }
            return .property(PropertyDetails(
                estimatedValue: estimatedValue,
                propertyType: propertyType,
                address: address,
                acquiredAt: acquiredAt,
                linkedLoanID: linkedLoanID
            ))
        case .cryptoWallet:
            guard let estimatedValue = makeCash(minorUnits: estimatedValueMinorUnits, currencyRawValue: estimatedValueCurrencyRawValue) else {
                return nil
            }
            return .cryptoWallet(CryptoWalletDetails(
                estimatedValue: estimatedValue,
                walletName: walletName,
                walletAddress: walletAddress,
                network: network
            ))
        case .job:
            guard let employerName else {
                return nil
            }
            return .job(JobDetails(employerName: employerName, position: position))
        case .subscription:
            guard let serviceName else {
                return nil
            }
            return .subscription(SubscriptionDetails(serviceName: serviceName))
        case .custom:
            guard
                let estimatedValue = makeCash(minorUnits: estimatedValueMinorUnits, currencyRawValue: estimatedValueCurrencyRawValue),
                let note,
                let isLiquid
            else {
                return nil
            }
            return .custom(CustomAssetDetails(
                estimatedValue: estimatedValue,
                note: note,
                isLiquid: isLiquid
            ))
        }
    }
    
    private func setBalance(_ cash: Cash) {
        balanceMinorUnits = cash.minorUnits
        balanceCurrencyRawValue = cash.currency.rawValue
    }
    
    private func setCurrentBalance(_ cash: Cash) {
        currentBalanceMinorUnits = cash.minorUnits
        currentBalanceCurrencyRawValue = cash.currency.rawValue
    }
    
    private func setInitialAmount(_ cash: Cash) {
        initialAmountMinorUnits = cash.minorUnits
        initialAmountCurrencyRawValue = cash.currency.rawValue
    }
    
    private func setInitialDebt(_ cash: Cash) {
        initialDebtMinorUnits = cash.minorUnits
        initialDebtCurrencyRawValue = cash.currency.rawValue
    }
    
    private func setRemainingDebt(_ cash: Cash) {
        remainingDebtMinorUnits = cash.minorUnits
        remainingDebtCurrencyRawValue = cash.currency.rawValue
    }
    
    private func setEstimatedValue(_ cash: Cash) {
        estimatedValueMinorUnits = cash.minorUnits
        estimatedValueCurrencyRawValue = cash.currency.rawValue
    }
    
    private func makeCash(minorUnits: Int64?, currencyRawValue: String?) -> Cash? {
        guard
            let minorUnits,
            let currencyRawValue,
            let currency = Currency(rawValue: currencyRawValue)
        else {
            return nil
        }
        
        return Cash(minor: minorUnits, currency: currency)
    }
    
    private static func stringValue(for decimal: Decimal) -> String {
        NSDecimalNumber(decimal: decimal).stringValue
    }

    private func makePriceHistory() -> [AssetPriceHistoryPoint] {
        guard let priceHistoryData else {
            return []
        }

        if let history = try? JSONDecoder().decode([AssetPriceHistoryPoint].self, from: priceHistoryData) {
            return history.sorted { $0.date < $1.date }
        }

        guard let legacyHistory = try? JSONDecoder().decode([LegacyAssetPriceHistoryPoint].self, from: priceHistoryData) else {
            return []
        }

        let sortedLegacyHistory = legacyHistory.sorted { $0.date < $1.date }
        var previousValueByCurrency: [Currency: Cash] = [:]

        return sortedLegacyHistory.map { legacyPoint in
            let previousValue = previousValueByCurrency[legacyPoint.value.currency]
            let priceDelta: Cash

            if let previousValue {
                priceDelta = legacyPoint.value - previousValue
            } else {
                priceDelta = Cash(minor: 0, currency: legacyPoint.value.currency)
            }

            previousValueByCurrency[legacyPoint.value.currency] = legacyPoint.value
            return AssetPriceHistoryPoint(
                date: legacyPoint.date,
                priceDelta: priceDelta
            )
        }
    }
}

private struct LegacyAssetPriceHistoryPoint: Decodable {
    let date: Date
    let value: Cash

    private enum CodingKeys: String, CodingKey {
        case date
        case valueMinorUnits
        case valueCurrencyRawValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let date = try container.decode(Date.self, forKey: .date)
        let minorUnits = try container.decode(Int64.self, forKey: .valueMinorUnits)
        let rawValue = try container.decode(String.self, forKey: .valueCurrencyRawValue)
        let currency = Currency(rawValue: rawValue) ?? .rub

        self.date = date
        self.value = Cash(minor: minorUnits, currency: currency)
    }
}
