import UIKit

struct CapitalListData {
    let items: [CapitalAssetListItem]
    let selectedFilter: CapitalAssetStateFilter
}

struct CapitalAssetListItem {
    let asset: Asset
    let currentValue: Cash?
}

struct CapitalListUIModel {
    let summary: CapitalSummaryUIModel
    let sections: [CapitalAssetSectionUIModel]
    let selectedFilter: CapitalAssetStateFilter
}

struct CapitalSummaryUIModel {
    let title: String
    let amountText: String
}

struct CapitalAssetSectionUIModel {
    let id: AssetSection
    let title: String
    let cells: [CapitalAssetCellUIModel]
}

struct CapitalAssetCellUIModel: Identifiable {
    let id: UUID
    let name: String
    let valueText: String
    let detailsText: String
    let iconName: String
    let tintColor: UIColor
}

enum CapitalListViewState {
    case loading
    case content(CapitalListUIModel)
    case empty(CapitalAssetStateFilter)
    case error(String)
}

enum CapitalAssetStateFilter: CaseIterable {
    case active
    case archived

    var title: String {
        switch self {
        case .active:
            return "Активные"
        case .archived:
            return "Архив"
        }
    }

    var emptyTitle: String {
        switch self {
        case .active:
            return "Активных ассетов пока нет"
        case .archived:
            return "Архивированных ассетов пока нет"
        }
    }

    func includes(_ asset: Asset) -> Bool {
        switch self {
        case .active:
            return asset.state == .active
        case .archived:
            return asset.state == .archived
        }
    }
}

extension CapitalAssetCellUIModel {
    init(item: CapitalAssetListItem) {
        let asset = item.asset
        let descriptor = CapitalAssetKindDescriptor(kind: asset.kind)
        
        self.id = asset.id
        self.name = asset.name
        self.valueText = item.currentValue.map {
            $0.decimalValue.formattedCurrencyAmount(currency: $0.currency)
        } ?? ""
        self.detailsText = Self.makeDetailsText(for: asset.kind, fallback: descriptor.title)
        self.iconName = asset.iconName ?? descriptor.iconName
        self.tintColor = descriptor.tintColor
    }
    
    private static func makeDetailsText(for kind: AssetKind, fallback: String) -> String {
        let lines: [String]
        
        switch kind {
        case .cash(let details):
            lines = [
                "Валюта: \(details.balance.currency.rawValue)"
            ]
        case .bankAccount(let details):
            lines = [
                makeLine(title: "Банк", value: details.bankName),
                details.accountNumberLastDigits.map { "Счет: ••\($0)" },
                "Валюта: \(details.balance.currency.rawValue)"
            ].compactMap { $0 }
        case .deposit(let details):
            lines = [
                makeLine(title: "Банк", value: details.bankName),
                details.maturityDate.map { "Дата закрытия: \(format($0))" },
                "Ставка: \(formatRate(details.annualInterestRate))%"
            ].compactMap { $0 }
        case .loan(let details):
            lines = [
                makeLine(title: "Кредитор", value: details.lenderName),
                "Ставка: \(formatRate(details.annualInterestRate))%",
                details.linkedPropertyID == nil ? nil : "Связанное имущество: есть"
            ].compactMap { $0 }
        case .property(let details):
            lines = [
                makeLine(title: "Тип", value: details.propertyType),
                makeLine(title: "Адрес", value: details.address),
                details.linkedLoanID == nil ? nil : "Связанный кредит: есть"
            ].compactMap { $0 }
        case .cryptoWallet(let details):
            lines = [
                makeLine(title: "Кошелек", value: details.walletName),
                makeLine(title: "Сеть", value: details.network),
                makeLine(title: "Адрес", value: details.walletAddress)
            ].compactMap { $0 }
        case .job(let details):
            lines = [
                makeLine(title: "Работодатель", value: details.employerName),
                makeLine(title: "Должность", value: details.position)
            ].compactMap { $0 }
        case .subscription(let details):
            lines = [
                makeLine(title: "Сервис", value: details.serviceName)
            ].compactMap { $0 }
        case .custom(let details):
            lines = [
                makeLine(title: "Заметка", value: details.note),
                details.isLiquid ? "Платежное средство" : "Не платежное средство"
            ].compactMap { $0 }
        }
        
        let detailsText = lines
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: "\n")
        
        return detailsText.isEmpty ? fallback : detailsText
    }
    
    private static func makeLine(title: String, value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        
        return "\(title): \(value)"
    }
    
    private static func format(_ cash: Cash) -> String {
        cash.decimalValue.formattedCurrencyAmount(currency: cash.currency)
    }
    
    private static func format(_ date: Date) -> String {
        date.russianMediumDateString()
    }
    
    private static func formatRate(_ rate: Decimal) -> String {
        rate.formattedNumber(maximumFractionDigits: 2)
    }
}

struct CapitalAssetKindDescriptor {
    let title: String
    let iconName: String
    let tintColor: UIColor
    
    init(kind: AssetKind) {
        switch kind {
        case .cash:
            self.title = "Наличные"
            self.iconName = "banknote.fill"
            self.tintColor = .systemGreen
        case .bankAccount:
            self.title = "Банковский счет"
            self.iconName = "creditcard.fill"
            self.tintColor = .systemBlue
        case .deposit:
            self.title = "Вклад"
            self.iconName = "building.columns.fill"
            self.tintColor = .systemTeal
        case .loan:
            self.title = "Кредит"
            self.iconName = "minus.circle.fill"
            self.tintColor = .systemRed
        case .property:
            self.title = "Имущество"
            self.iconName = "house.fill"
            self.tintColor = .systemBrown
        case .cryptoWallet:
            self.title = "Криптокошелек"
            self.iconName = "bitcoinsign.circle.fill"
            self.tintColor = .systemOrange
        case .job:
            self.title = "Работа"
            self.iconName = "briefcase.fill"
            self.tintColor = .systemIndigo
        case .subscription:
            self.title = "Подписка"
            self.iconName = "tv.fill"
            self.tintColor = .systemPurple
        case .custom:
            self.title = "Другое"
            self.iconName = "square.grid.2x2.fill"
            self.tintColor = .systemGray
        }
    }
}
