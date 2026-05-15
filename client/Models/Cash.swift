import Foundation

struct Cash: Equatable, Encodable, Hashable {
    var minorUnits: Int64
    var currency: Currency
        
    var decimalValue: Decimal {
        let multiplier = Decimal(pow(10.0, Double(currency.fractionalDigits)))
        return Decimal(minorUnits) / multiplier
    }
    
    var fraction: Int {
        let multiplier = (pow(10, currency.fractionalDigits) as NSDecimalNumber).int64Value
        return Int(minorUnits % multiplier)
    }
    
    init(minor: Int64, currency: Currency = .rub) {
        self.minorUnits = minor
        self.currency = currency
    }
    
    init(_ value: Decimal, currency: Currency = .rub) {
        let multiplier: Decimal = pow(10.0, currency.fractionalDigits)
        self.minorUnits = (value * multiplier as NSDecimalNumber).int64Value
        self.currency = currency
    }
}

// MARK: - Арифметика
extension Cash {
    static func +(lhs: Cash, rhs: Cash) -> Cash {
        precondition(lhs.currency == rhs.currency, "Currency mismatch")
        return Cash(minor: lhs.minorUnits + rhs.minorUnits, currency: lhs.currency)
    }
    
    static func -(lhs: Cash, rhs: Cash) -> Cash {
        precondition(lhs.currency == rhs.currency)
        return Cash(minor: lhs.minorUnits - rhs.minorUnits, currency: lhs.currency)
    }
    
    static prefix func -(cash: Cash) -> Cash {
        Cash(minor: -cash.minorUnits, currency: cash.currency)
    }
    
    static func *(cash: Cash, factor: Decimal) -> Cash {
        let result = cash.decimalValue * factor
        return Cash(result, currency: cash.currency)
    }
}

