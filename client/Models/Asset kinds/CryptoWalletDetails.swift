import Foundation

struct CryptoWalletDetails: Encodable, Equatable {
    var estimatedValue: Cash
    var walletName: String?
    var walletAddress: String?
    var network: String?
}
