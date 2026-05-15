import Foundation

enum CapitalAssetFormMode {
    case create
    case edit(assetID: UUID)
}

enum CapitalAssetKindOption: Int, CaseIterable {
    case cash
    case bankAccount
    case deposit
    case loan
    case property
    case cryptoWallet
    case job
    case subscription
    case custom
    
    var title: String {
        switch self {
        case .cash:
            return "Наличные"
        case .bankAccount:
            return "Банковский счет"
        case .deposit:
            return "Вклад"
        case .loan:
            return "Кредит"
        case .property:
            return "Имущество"
        case .cryptoWallet:
            return "Криптокошелек"
        case .job:
            return "Работа"
        case .subscription:
            return "Подписка"
        case .custom:
            return "Другое"
        }
    }
    
    var iconName: String {
        switch self {
        case .cash:
            return "banknote.fill"
        case .bankAccount:
            return "creditcard.fill"
        case .deposit:
            return "building.columns.fill"
        case .loan:
            return "minus.circle.fill"
        case .property:
            return "house.fill"
        case .cryptoWallet:
            return "bitcoinsign.circle.fill"
        case .job:
            return "briefcase.fill"
        case .subscription:
            return "tv.fill"
        case .custom:
            return "square.grid.2x2.fill"
        }
    }
}

struct CapitalAddData {
    let kinds: [CapitalAssetKindOption]
    let currencies: [Currency]
    let propertyOptions: [CapitalLinkedAssetOption]
    let loanOptions: [CapitalLinkedAssetOption]
    let formMode: CapitalAssetFormMode
    let prefill: CapitalAddPrefill?
}

struct CapitalLinkedAssetOption: Identifiable {
    let id: UUID
    let title: String
}

struct CapitalAddSaveRequest {
    let name: String
    let kind: CapitalAssetKindOption
    let currency: Currency
    let details: CapitalAssetDetailsDraft
    let includeInNetWorth: Bool
    let canAddManualTransaction: Bool
}

struct CapitalAddPrefill {
    let name: String
    let kind: CapitalAssetKindOption
    let currency: Currency
    let details: CapitalAssetDetailsDraft
    let includeInNetWorth: Bool
    let canAddManualTransaction: Bool
}

enum CapitalAssetDetailsDraft {
    case cash(balance: Decimal)
    case bankAccount(
        balance: Decimal,
        bankName: String,
        accountNumberLastDigits: String?
    )
    case deposit(
        initialAmount: Decimal,
        currentBalance: Decimal,
        bankName: String?,
        openedAt: Date,
        maturityDate: Date?,
        annualInterestRate: Decimal,
        isLiquid: Bool
    )
    case loan(
        initialDebt: Decimal,
        remainingDebt: Decimal,
        lenderName: String?,
        annualInterestRate: Decimal,
        linkedPropertyID: UUID?
    )
    case property(
        estimatedValue: Decimal,
        propertyType: String,
        address: String?,
        acquiredAt: Date?,
        linkedLoanID: UUID?
    )
    case cryptoWallet(
        estimatedValue: Decimal,
        walletName: String?,
        walletAddress: String?,
        network: String?
    )
    case job(
        employerName: String,
        position: String?
    )
    case subscription(serviceName: String)
    case custom(
        estimatedValue: Decimal,
        note: String,
        isLiquid: Bool
    )
}

enum CapitalAddViewState {
    case loading
    case content(CapitalAddData)
    case saved
    case error(String)
}
