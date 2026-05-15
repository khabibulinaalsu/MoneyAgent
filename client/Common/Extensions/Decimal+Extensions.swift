import Foundation

extension Decimal {
    func formattedNumber(
        locale: Locale = Locale(identifier: "ru_RU"),
        groupingSeparator: String? = " ",
        minimumFractionDigits: Int = 0,
        maximumFractionDigits: Int
    ) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = groupingSeparator
        formatter.minimumFractionDigits = minimumFractionDigits
        formatter.maximumFractionDigits = maximumFractionDigits
        
        let number = NSDecimalNumber(decimal: self)
        return formatter.string(from: number) ?? "\(number)"
    }
    
    func formattedCurrencyAmount(
        currency: Currency,
        sign: String = "",
        groupingSeparator: String? = " "
    ) -> String {
        let amountText = formattedNumber(
            groupingSeparator: groupingSeparator,
            maximumFractionDigits: currency.fractionalDigits
        )
        
        return "\(sign)\(amountText) \(currency.symbol)"
    }
}
