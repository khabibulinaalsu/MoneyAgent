import Foundation

struct BankAccountDetails: Encodable, Equatable {
    var balance: Cash
    var bankName: String
    var accountNumberLastDigits: String?
}
