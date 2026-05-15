import Foundation

protocol CapitalAddBusinessLogic: AnyObject {
    func viewDidLoad()
    func saveAsset(_ request: CapitalAddSaveRequest)
}

final class CapitalAddInteractor: CapitalAddBusinessLogic {
    private let dataManager: DataManager
    private let presenter: CapitalAddPresentationLogic
    private let formMode: CapitalAssetFormMode
    
    init(
        dataManager: DataManager,
        presenter: CapitalAddPresentationLogic,
        formMode: CapitalAssetFormMode
    ) {
        self.dataManager = dataManager
        self.presenter = presenter
        self.formMode = formMode
    }
    
    func viewDidLoad() {
        Task {
            do {
                let assets = try await dataManager.fetchAssets()
                let prefill = try await makePrefill(for: formMode, assets: assets)

                presenter.present(data: CapitalAddData(
                    kinds: CapitalAssetKindOption.allCases,
                    currencies: Currency.allCases,
                    propertyOptions: assets.compactMap { asset in
                        guard case .property = asset.kind else { return nil }
                        return CapitalLinkedAssetOption(id: asset.id, title: asset.name)
                    },
                    loanOptions: assets.compactMap { asset in
                        guard case .loan = asset.kind else { return nil }
                        return CapitalLinkedAssetOption(id: asset.id, title: asset.name)
                    },
                    formMode: formMode,
                    prefill: prefill
                ))
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    func saveAsset(_ request: CapitalAddSaveRequest) {
        Task {
            do {
                switch formMode {
                case .create:
                    let asset = makeNewAsset(from: request)
                    try await dataManager.createAsset(asset)
                case .edit(let assetID):
                    try await updateAsset(id: assetID, with: request)
                }
                presenter.presentSaved()
            } catch {
                presenter.present(error: error)
            }
        }
    }
    
    private func makePrefill(for mode: CapitalAssetFormMode, assets: [Asset]) async throws -> CapitalAddPrefill? {
        guard case .edit(let assetID) = mode else {
            return nil
        }

        let asset: Asset
        if let assetFromList = assets.first(where: { $0.id == assetID }) {
            asset = assetFromList
        } else if let loadedAsset = try await dataManager.asset(id: assetID) {
            asset = loadedAsset
        } else {
            throw DataManagerError.notFound
        }

        let kind = try kindOption(for: asset.kind)
        return CapitalAddPrefill(
            name: asset.name,
            kind: kind,
            currency: asset.valuationCurrency,
            details: makeDetailsDraft(from: asset.kind),
            includeInNetWorth: asset.includeInNetWorth,
            canAddManualTransaction: asset.canAddManualTransaction
        )
    }

    private func makeNewAsset(from request: CapitalAddSaveRequest) -> Asset {
        let kind = makeKind(from: request.details, currency: request.currency)
        let initialPriceHistory: [AssetPriceHistoryPoint]

        if let initialValue = currentValue(for: kind) {
            initialPriceHistory = [
                AssetPriceHistoryPoint(
                    date: Date(),
                    priceDelta: initialValue
                )
            ]
        } else {
            initialPriceHistory = []
        }

        return Asset(
            id: UUID(),
            state: .active,
            name: request.name,
            iconName: request.kind.iconName,
            kind: kind,
            valuationCurrency: request.currency,
            regularCashflows: [],
            canAddManualTransaction: request.canAddManualTransaction,
            includeInNetWorth: request.includeInNetWorth,
            priceHistory: initialPriceHistory
        )
    }

    private func updateAsset(id: UUID, with request: CapitalAddSaveRequest) async throws {
        guard var existingAsset = try await dataManager.asset(id: id) else {
            throw DataManagerError.notFound
        }

        let expectedKind = try kindOption(for: existingAsset.kind)
        guard expectedKind == request.kind else {
            throw DataManagerError.notFound
        }

        let oldCurrentValue = currentValue(for: existingAsset.kind)
        let updatedKind = makeKind(from: request.details, currency: existingAsset.valuationCurrency)

        existingAsset.name = request.name
        existingAsset.iconName = request.kind.iconName
        existingAsset.kind = updatedKind
        existingAsset.includeInNetWorth = request.includeInNetWorth
        existingAsset.canAddManualTransaction = request.canAddManualTransaction

        if let oldCurrentValue,
           let newCurrentValue = currentValue(for: updatedKind),
           oldCurrentValue.currency == newCurrentValue.currency {
            let delta = newCurrentValue - oldCurrentValue
            if delta.minorUnits != 0 {
                existingAsset.priceHistory.append(AssetPriceHistoryPoint(
                    date: Date(),
                    priceDelta: delta
                ))
                existingAsset.priceHistory.sort { $0.date < $1.date }
            }
        }

        try await dataManager.updateAsset(existingAsset)
    }

    private func makeKind(from details: CapitalAssetDetailsDraft, currency: Currency) -> AssetKind {
        let kind: AssetKind
        
        switch details {
        case .cash(let balance):
            kind = .cash(CashAssetDetails(
                balance: Cash(balance, currency: currency)
            ))
        case .bankAccount(let balance, let bankName, let accountNumberLastDigits):
            kind = .bankAccount(BankAccountDetails(
                balance: Cash(balance, currency: currency),
                bankName: bankName,
                accountNumberLastDigits: accountNumberLastDigits
            ))
        case .deposit(let initialAmount, let currentBalance, let bankName, let openedAt, let maturityDate, let annualInterestRate, let isLiquid):
            kind = .deposit(DepositDetails(
                initialAmount: Cash(initialAmount, currency: currency),
                currentBalance: Cash(currentBalance, currency: currency),
                bankName: bankName,
                openedAt: openedAt,
                maturityDate: maturityDate,
                annualInterestRate: annualInterestRate,
                isLiquid: isLiquid
            ))
        case .loan(let initialDebt, let remainingDebt, let lenderName, let annualInterestRate, let linkedPropertyID):
            kind = .loan(LoanDetails(
                initialDebt: Cash(initialDebt, currency: currency),
                remainingDebt: Cash(remainingDebt, currency: currency),
                lenderName: lenderName,
                annualInterestRate: annualInterestRate,
                linkedPropertyID: linkedPropertyID
            ))
        case .property(let estimatedValue, let propertyType, let address, let acquiredAt, let linkedLoanID):
            kind = .property(PropertyDetails(
                estimatedValue: Cash(estimatedValue, currency: currency),
                propertyType: propertyType,
                address: address,
                acquiredAt: acquiredAt,
                linkedLoanID: linkedLoanID
            ))
        case .cryptoWallet(let estimatedValue, let walletName, let walletAddress, let network):
            kind = .cryptoWallet(CryptoWalletDetails(
                estimatedValue: Cash(estimatedValue, currency: currency),
                walletName: walletName,
                walletAddress: walletAddress,
                network: network
            ))
        case .job(let employerName, let position):
            kind = .job(JobDetails(
                employerName: employerName,
                position: position
            ))
        case .subscription(let serviceName):
            kind = .subscription(SubscriptionDetails(serviceName: serviceName))
        case .custom(let estimatedValue, let note, let isLiquid):
            kind = .custom(CustomAssetDetails(
                estimatedValue: Cash(estimatedValue, currency: currency),
                note: note,
                isLiquid: isLiquid
            ))
        }
        
        return kind
    }

    private func makeDetailsDraft(from kind: AssetKind) -> CapitalAssetDetailsDraft {
        switch kind {
        case .cash(let details):
            return .cash(balance: details.balance.decimalValue)
        case .bankAccount(let details):
            return .bankAccount(
                balance: details.balance.decimalValue,
                bankName: details.bankName,
                accountNumberLastDigits: details.accountNumberLastDigits
            )
        case .deposit(let details):
            return .deposit(
                initialAmount: details.initialAmount.decimalValue,
                currentBalance: details.currentBalance.decimalValue,
                bankName: details.bankName,
                openedAt: details.openedAt,
                maturityDate: details.maturityDate,
                annualInterestRate: details.annualInterestRate,
                isLiquid: details.isLiquid
            )
        case .loan(let details):
            return .loan(
                initialDebt: details.initialDebt.decimalValue,
                remainingDebt: details.remainingDebt.decimalValue,
                lenderName: details.lenderName,
                annualInterestRate: details.annualInterestRate,
                linkedPropertyID: details.linkedPropertyID
            )
        case .property(let details):
            return .property(
                estimatedValue: details.estimatedValue.decimalValue,
                propertyType: details.propertyType,
                address: details.address,
                acquiredAt: details.acquiredAt,
                linkedLoanID: details.linkedLoanID
            )
        case .cryptoWallet(let details):
            return .cryptoWallet(
                estimatedValue: details.estimatedValue.decimalValue,
                walletName: details.walletName,
                walletAddress: details.walletAddress,
                network: details.network
            )
        case .job(let details):
            return .job(
                employerName: details.employerName,
                position: details.position
            )
        case .subscription(let details):
            return .subscription(serviceName: details.serviceName)
        case .custom(let details):
            return .custom(
                estimatedValue: details.estimatedValue.decimalValue,
                note: details.note,
                isLiquid: details.isLiquid
            )
        }
    }

    private func kindOption(for kind: AssetKind) throws -> CapitalAssetKindOption {
        switch kind {
        case .cash:
            return .cash
        case .bankAccount:
            return .bankAccount
        case .deposit:
            return .deposit
        case .loan:
            return .loan
        case .property:
            return .property
        case .cryptoWallet:
            return .cryptoWallet
        case .job:
            return .job
        case .subscription:
            return .subscription
        case .custom:
            return .custom
        }
    }

    private func currentValue(for kind: AssetKind) -> Cash? {
        switch kind {
        case .cash(let details):
            return details.balance
        case .bankAccount(let details):
            return details.balance
        case .deposit(let details):
            return details.currentBalance
        case .loan(let details):
            return -details.remainingDebt
        case .property(let details):
            return details.estimatedValue
        case .cryptoWallet(let details):
            return details.estimatedValue
        case .custom(let details):
            return details.estimatedValue
        case .job, .subscription:
            return nil
        }
    }
}
