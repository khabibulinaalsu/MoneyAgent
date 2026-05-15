import Foundation

struct RegularCashflow: Encodable, Identifiable {
    let id: UUID
    var name: String
    var direction: TransactionType
    var amountRule: CashflowAmountRule
    var schedule: Period
    var transactionDraft: TransactionDraft
    var autoGenerateTransaction: Bool
    var startDate: Date?
    var endDate: Date?
    
    init(
        id: UUID = UUID(),
        name: String,
        direction: TransactionType,
        amountRule: CashflowAmountRule,
        schedule: Period,
        transactionDraft: TransactionDraft,
        autoGenerateTransaction: Bool = true,
        startDate: Date? = nil,
        endDate: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.direction = direction
        self.amountRule = amountRule
        self.schedule = schedule
        self.transactionDraft = transactionDraft
        self.autoGenerateTransaction = autoGenerateTransaction
        self.startDate = startDate
        self.endDate = endDate
    }
    
    func generateTransactions(assetId: UUID, from: Date, to: Date) -> [Transaction] {
        guard autoGenerateTransaction else { return [] }
        
        // TODO: Рассчитать даты по `schedule`, сумму по `amountRule`,
        // затем собрать Transaction и вернуть.
        return []
    }
}

struct TransactionDraft: Codable, Equatable {
    var title: String
    var categoryId: UUID?
    var comment: String?
    var counterparty: String?
}

enum CashflowAmountRule: Encodable, Equatable {
    case fixed(Cash)
    case variable(Cash?)
    case percentage(rate: Decimal, base: CashflowPercentageBase)
}

enum CashflowPercentageBase: Encodable, Equatable {
    case assetCurrentValue
    case depositBalance
    case loanRemainingDebt
    case custom(Cash)
}

enum Period: Codable, Equatable {
    case everyNDay(n: Int)
    case everyNWeek(days: [WeekDay], n: Int)
    case everyNMonths(days: [Int], n: Int)
}

enum WeekDay: Int, Codable, CaseIterable {
    case monday = 0
    case tuesday = 1
    case wednesday = 2
    case thursday = 3
    case friday = 4
    case saturday = 5
    case sunday = 6
    
    func dayOfWeekNumber() -> Int {
        (rawValue + 1 - firstDayOfWeek) % 7
    }
    
    init(from date: Date) {
        let num = Calendar.current.component(.weekday, from: date) - 2
        self.init(number: num)
    }
    
    init(number: Int) {
        switch number % 7 {
        case 0: self = .monday
        case 1: self = .tuesday
        case 2: self = .wednesday
        case 3: self = .thursday
        case 4: self = .friday
        case 5: self = .saturday
        default: self = .sunday
        }
    }
}

let firstDayOfWeek: Int = Calendar.current.firstWeekday
