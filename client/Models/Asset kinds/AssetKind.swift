import Foundation

enum AssetKind: Encodable, Equatable {
    case cash(CashAssetDetails)
    case bankAccount(BankAccountDetails)
    case deposit(DepositDetails)
    case loan(LoanDetails)
    case property(PropertyDetails)
    case cryptoWallet(CryptoWalletDetails)
    case job(JobDetails)
    case subscription(SubscriptionDetails)
    case custom(CustomAssetDetails)
}
