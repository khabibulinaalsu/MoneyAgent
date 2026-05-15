import Foundation

enum Currency: String, Encodable, CaseIterable {
    case rub = "RUB"
    case usd = "USD"
    case euro = "EUR"
    case gbp = "GBP"
    case cny = "CNY"
    
    case btc = "BTC"
    case eth = "ETH"
    case usdt = "USDT"
    
    var symbol: String {
        switch self {
        case .rub: return "₽"
        case .usd: return "$"
        case .euro: return "€"
        case .gbp: return "£"
        case .cny: return "¥"
        case .btc: return "₿"
        case .eth: return "Ξ"
        case .usdt: return "₮"
        }
    }
    
    var fractionalDigits: Int {
        return isCrypto ? 8 : 2
    }
    
    var isCrypto: Bool {
        switch self {
        case .btc, .eth, .usdt: return true
        default: return false
        }
    }
}
