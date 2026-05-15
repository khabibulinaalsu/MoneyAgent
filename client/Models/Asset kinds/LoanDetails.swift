import Foundation

struct LoanDetails: Encodable, Equatable {
    var initialDebt: Cash
    var remainingDebt: Cash
    var lenderName: String?
    var annualInterestRate: Decimal
    var linkedPropertyID: UUID?
}
