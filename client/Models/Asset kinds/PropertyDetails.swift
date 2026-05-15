import Foundation

struct PropertyDetails: Encodable, Equatable {
    var estimatedValue: Cash
    var propertyType: String
    var address: String?
    var acquiredAt: Date?
    var linkedLoanID: UUID?
}
