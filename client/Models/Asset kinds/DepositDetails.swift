import Foundation

struct DepositDetails: Encodable, Equatable {
    var initialAmount: Cash
    var currentBalance: Cash
    var bankName: String?
    var openedAt: Date
    var maturityDate: Date?
    var annualInterestRate: Decimal
    var isLiquid: Bool
}
