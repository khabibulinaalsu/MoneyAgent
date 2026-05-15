import Foundation
import SwiftData

@Model
final class RegularCashFlowEntity {
    enum TransactionTypeRawValue: String {
        case operation
        case transfer
    }
    
    enum AmountRuleRawValue: String {
        case fixed
        case variable
        case percentage
    }
    
    enum PercentageBaseRawValue: String {
        case assetCurrentValue
        case depositBalance
        case loanRemainingDebt
        case custom
    }
    
    enum PeriodRawValue: String {
        case everyNDay
        case everyNWeek
        case everyNMonths
    }
    
    @Attribute(.unique) var id: UUID
    var assetID: UUID?
    var name: String
    var directionRawValue: String
    var directionDestinationAssetID: UUID?
    var directionDestinationCashMinorUnits: Int64?
    var directionDestinationCashCurrencyRawValue: String?
    var amountRuleRawValue: String
    var amountRuleCashMinorUnits: Int64?
    var amountRuleCashCurrencyRawValue: String?
    var percentageRateRawValue: String?
    var percentageBaseRawValue: String?
    var percentageBaseCustomCashMinorUnits: Int64?
    var percentageBaseCustomCashCurrencyRawValue: String?
    var periodRawValue: String
    var periodN: Int
    var periodWeekDaysRawValues: [Int]
    var periodMonthDays: [Int]
    var draftTitle: String
    var draftCategoryID: UUID?
    var draftComment: String?
    var draftCounterparty: String?
    var autoGenerateTransaction: Bool
    var startDate: Date?
    var endDate: Date?
    
    init(
        id: UUID,
        assetID: UUID? = nil,
        name: String,
        directionRawValue: String,
        directionDestinationAssetID: UUID? = nil,
        directionDestinationCashMinorUnits: Int64? = nil,
        directionDestinationCashCurrencyRawValue: String? = nil,
        amountRuleRawValue: String,
        amountRuleCashMinorUnits: Int64? = nil,
        amountRuleCashCurrencyRawValue: String? = nil,
        percentageRateRawValue: String? = nil,
        percentageBaseRawValue: String? = nil,
        percentageBaseCustomCashMinorUnits: Int64? = nil,
        percentageBaseCustomCashCurrencyRawValue: String? = nil,
        periodRawValue: String,
        periodN: Int,
        periodWeekDaysRawValues: [Int] = [],
        periodMonthDays: [Int] = [],
        draftTitle: String,
        draftCategoryID: UUID? = nil,
        draftComment: String? = nil,
        draftCounterparty: String? = nil,
        autoGenerateTransaction: Bool,
        startDate: Date? = nil,
        endDate: Date? = nil
    ) {
        self.id = id
        self.assetID = assetID
        self.name = name
        self.directionRawValue = directionRawValue
        self.directionDestinationAssetID = directionDestinationAssetID
        self.directionDestinationCashMinorUnits = directionDestinationCashMinorUnits
        self.directionDestinationCashCurrencyRawValue = directionDestinationCashCurrencyRawValue
        self.amountRuleRawValue = amountRuleRawValue
        self.amountRuleCashMinorUnits = amountRuleCashMinorUnits
        self.amountRuleCashCurrencyRawValue = amountRuleCashCurrencyRawValue
        self.percentageRateRawValue = percentageRateRawValue
        self.percentageBaseRawValue = percentageBaseRawValue
        self.percentageBaseCustomCashMinorUnits = percentageBaseCustomCashMinorUnits
        self.percentageBaseCustomCashCurrencyRawValue = percentageBaseCustomCashCurrencyRawValue
        self.periodRawValue = periodRawValue
        self.periodN = periodN
        self.periodWeekDaysRawValues = periodWeekDaysRawValues
        self.periodMonthDays = periodMonthDays
        self.draftTitle = draftTitle
        self.draftCategoryID = draftCategoryID
        self.draftComment = draftComment
        self.draftCounterparty = draftCounterparty
        self.autoGenerateTransaction = autoGenerateTransaction
        self.startDate = startDate
        self.endDate = endDate
    }
    
    convenience init(regularCashflow: RegularCashflow, assetID: UUID? = nil) {
        let directionStorage = Self.storageValues(for: regularCashflow.direction)
        let amountRuleStorage = Self.storageValues(for: regularCashflow.amountRule)
        let periodStorage = Self.storageValues(for: regularCashflow.schedule)
        
        self.init(
            id: regularCashflow.id,
            assetID: assetID,
            name: regularCashflow.name,
            directionRawValue: directionStorage.rawValue,
            directionDestinationAssetID: directionStorage.destinationAssetID,
            directionDestinationCashMinorUnits: directionStorage.destinationCash?.minorUnits,
            directionDestinationCashCurrencyRawValue: directionStorage.destinationCash?.currency.rawValue,
            amountRuleRawValue: amountRuleStorage.rawValue,
            amountRuleCashMinorUnits: amountRuleStorage.cash?.minorUnits,
            amountRuleCashCurrencyRawValue: amountRuleStorage.cash?.currency.rawValue,
            percentageRateRawValue: amountRuleStorage.percentageRate.map(Self.stringValue(for:)),
            percentageBaseRawValue: amountRuleStorage.percentageBaseRawValue,
            percentageBaseCustomCashMinorUnits: amountRuleStorage.percentageBaseCustomCash?.minorUnits,
            percentageBaseCustomCashCurrencyRawValue: amountRuleStorage.percentageBaseCustomCash?.currency.rawValue,
            periodRawValue: periodStorage.rawValue,
            periodN: periodStorage.n,
            periodWeekDaysRawValues: periodStorage.weekDaysRawValues,
            periodMonthDays: periodStorage.monthDays,
            draftTitle: regularCashflow.transactionDraft.title,
            draftCategoryID: regularCashflow.transactionDraft.categoryId,
            draftComment: regularCashflow.transactionDraft.comment,
            draftCounterparty: regularCashflow.transactionDraft.counterparty,
            autoGenerateTransaction: regularCashflow.autoGenerateTransaction,
            startDate: regularCashflow.startDate,
            endDate: regularCashflow.endDate
        )
    }
    
    func toDomain() -> RegularCashflow? {
        guard
            let direction = makeTransactionType(),
            let amountRule = makeAmountRule(),
            let schedule = makePeriod()
        else {
            return nil
        }
        
        return RegularCashflow(
            id: id,
            name: name,
            direction: direction,
            amountRule: amountRule,
            schedule: schedule,
            transactionDraft: TransactionDraft(
                title: draftTitle,
                categoryId: draftCategoryID,
                comment: draftComment,
                counterparty: draftCounterparty
            ),
            autoGenerateTransaction: autoGenerateTransaction,
            startDate: startDate,
            endDate: endDate
        )
    }
    
    private static func storageValues(
        for type: TransactionType
    ) -> (rawValue: String, destinationAssetID: UUID?, destinationCash: Cash?) {
        switch type {
        case .operation:
            return (TransactionTypeRawValue.operation.rawValue, nil, nil)
        case .transfer(let destinationAssetID, let destinationCash):
            return (TransactionTypeRawValue.transfer.rawValue, destinationAssetID, destinationCash)
        }
    }
    
    private static func storageValues(
        for rule: CashflowAmountRule
    ) -> (
        rawValue: String,
        cash: Cash?,
        percentageRate: Decimal?,
        percentageBaseRawValue: String?,
        percentageBaseCustomCash: Cash?
    ) {
        switch rule {
        case .fixed(let cash):
            return (AmountRuleRawValue.fixed.rawValue, cash, nil, nil, nil)
        case .variable(let cash):
            return (AmountRuleRawValue.variable.rawValue, cash, nil, nil, nil)
        case .percentage(let rate, let base):
            let baseStorage = storageValues(for: base)
            return (
                AmountRuleRawValue.percentage.rawValue,
                nil,
                rate,
                baseStorage.rawValue,
                baseStorage.customCash
            )
        }
    }
    
    private static func storageValues(
        for base: CashflowPercentageBase
    ) -> (rawValue: String, customCash: Cash?) {
        switch base {
        case .assetCurrentValue:
            return (PercentageBaseRawValue.assetCurrentValue.rawValue, nil)
        case .depositBalance:
            return (PercentageBaseRawValue.depositBalance.rawValue, nil)
        case .loanRemainingDebt:
            return (PercentageBaseRawValue.loanRemainingDebt.rawValue, nil)
        case .custom(let cash):
            return (PercentageBaseRawValue.custom.rawValue, cash)
        }
    }
    
    private static func storageValues(
        for period: Period
    ) -> (rawValue: String, n: Int, weekDaysRawValues: [Int], monthDays: [Int]) {
        switch period {
        case .everyNDay(let n):
            return (PeriodRawValue.everyNDay.rawValue, n, [], [])
        case .everyNWeek(let days, let n):
            return (PeriodRawValue.everyNWeek.rawValue, n, days.map(\.rawValue), [])
        case .everyNMonths(let days, let n):
            return (PeriodRawValue.everyNMonths.rawValue, n, [], days)
        }
    }
    
    private func makeTransactionType() -> TransactionType? {
        guard let type = TransactionTypeRawValue(rawValue: directionRawValue) else {
            return nil
        }
        
        switch type {
        case .operation:
            return .operation
        case .transfer:
            guard
                let directionDestinationAssetID,
                let directionDestinationCashMinorUnits,
                let directionDestinationCashCurrencyRawValue,
                let currency = Currency(rawValue: directionDestinationCashCurrencyRawValue)
            else {
                return nil
            }
            
            return .transfer(
                destiationAssetID: directionDestinationAssetID,
                destiationCash: Cash(minor: directionDestinationCashMinorUnits, currency: currency)
            )
        }
    }
    
    private func makeAmountRule() -> CashflowAmountRule? {
        guard let rule = AmountRuleRawValue(rawValue: amountRuleRawValue) else {
            return nil
        }
        
        switch rule {
        case .fixed:
            guard let cash = makeCash(minorUnits: amountRuleCashMinorUnits, currencyRawValue: amountRuleCashCurrencyRawValue) else {
                return nil
            }
            return .fixed(cash)
        case .variable:
            return .variable(makeCash(minorUnits: amountRuleCashMinorUnits, currencyRawValue: amountRuleCashCurrencyRawValue))
        case .percentage:
            guard
                let percentageRateRawValue,
                let rate = Decimal(string: percentageRateRawValue),
                let base = makePercentageBase()
            else {
                return nil
            }
            return .percentage(rate: rate, base: base)
        }
    }
    
    private func makePercentageBase() -> CashflowPercentageBase? {
        guard
            let percentageBaseRawValue,
            let base = PercentageBaseRawValue(rawValue: percentageBaseRawValue)
        else {
            return nil
        }
        
        switch base {
        case .assetCurrentValue:
            return .assetCurrentValue
        case .depositBalance:
            return .depositBalance
        case .loanRemainingDebt:
            return .loanRemainingDebt
        case .custom:
            guard let cash = makeCash(
                minorUnits: percentageBaseCustomCashMinorUnits,
                currencyRawValue: percentageBaseCustomCashCurrencyRawValue
            ) else {
                return nil
            }
            return .custom(cash)
        }
    }
    
    private func makePeriod() -> Period? {
        guard let period = PeriodRawValue(rawValue: periodRawValue) else {
            return nil
        }
        
        switch period {
        case .everyNDay:
            return .everyNDay(n: periodN)
        case .everyNWeek:
            return .everyNWeek(days: periodWeekDaysRawValues.compactMap(Self.weekDay), n: periodN)
        case .everyNMonths:
            return .everyNMonths(days: periodMonthDays, n: periodN)
        }
    }
    
    private static func weekDay(rawValue: Int) -> WeekDay? {
        let normalizedRawValue = ((rawValue % 7) + 7) % 7
        return WeekDay(rawValue: normalizedRawValue)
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
}
