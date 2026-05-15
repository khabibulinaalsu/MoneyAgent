import UIKit

struct AssetDetailModel: Identifiable {
    let id: UUID
    let title: String
    let kindTitle: String
    let iconName: String
    let tintColor: UIColor
    let valueText: String
    let metadataRows: [AssetDetailMetadataRow]
    let isIncludedInNetWorth: Bool
    let canAddManualTransaction: Bool
    let canArchive: Bool
    let canUnarchive: Bool
}

struct AssetDetailMetadataRow {
    let title: String
    let value: String
}

extension AssetDetailModel {
    init(data: CapitalDetailData) {
        let asset = data.asset
        let descriptor = CapitalAssetKindDescriptor(kind: asset.kind)

        self.id = asset.id
        self.title = asset.name
        self.kindTitle = descriptor.title
        self.iconName = asset.iconName ?? descriptor.iconName
        self.tintColor = descriptor.tintColor
        self.valueText = data.currentValue.map {
            $0.decimalValue.formattedCurrencyAmount(currency: $0.currency)
        } ?? "Нет оценки"
        self.metadataRows = Self.makeMetadataRows(
            asset: asset,
            linkedAsset: data.linkedAsset
        )
        self.isIncludedInNetWorth = asset.isIncludedInNetWorth
        self.canAddManualTransaction = asset.canAddManualTransaction
        self.canArchive = asset.state == .active
        self.canUnarchive = asset.state == .archived
    }

    private static func makeMetadataRows(asset: Asset, linkedAsset: Asset?) -> [AssetDetailMetadataRow] {
        var rows = [
            AssetDetailMetadataRow(title: "Тип", value: CapitalAssetKindDescriptor(kind: asset.kind).title),
            AssetDetailMetadataRow(title: "Раздел", value: asset.section.title),
            AssetDetailMetadataRow(title: "Валюта оценки", value: asset.valuationCurrency.rawValue),
            AssetDetailMetadataRow(title: "Статус", value: stateTitle(asset.state))
        ]

        rows.append(contentsOf: detailRows(for: asset.kind, linkedAsset: linkedAsset))
        return rows
    }

    private static func detailRows(for kind: AssetKind, linkedAsset: Asset?) -> [AssetDetailMetadataRow] {
        switch kind {
        case .cash(let details):
            return [
                row(title: "Баланс", cash: details.balance)
            ]
        case .bankAccount(let details):
            return [
                row(title: "Баланс", cash: details.balance),
                row(title: "Банк", value: details.bankName),
                row(title: "Последние цифры счета", value: details.accountNumberLastDigits)
            ].compactMap { $0 }
        case .deposit(let details):
            return [
                row(title: "Начальная сумма", cash: details.initialAmount),
                row(title: "Текущий баланс", cash: details.currentBalance),
                row(title: "Банк", value: details.bankName),
                row(title: "Дата открытия", value: format(details.openedAt)),
                row(title: "Дата закрытия", value: details.maturityDate.map { format($0) }),
                row(title: "Ставка", value: "\(formatRate(details.annualInterestRate))%"),
                row(title: "Ликвидный", value: yesNo(details.isLiquid))
            ].compactMap { $0 }
        case .loan(let details):
            return [
                row(title: "Начальный долг", cash: details.initialDebt),
                row(title: "Остаток долга", cash: details.remainingDebt),
                row(title: "Кредитор", value: details.lenderName),
                row(title: "Ставка", value: "\(formatRate(details.annualInterestRate))%"),
                row(title: "Связанное имущество", value: linkedAsset?.name)
            ].compactMap { $0 }
        case .property(let details):
            return [
                row(title: "Оценка", cash: details.estimatedValue),
                row(title: "Тип имущества", value: details.propertyType),
                row(title: "Адрес", value: details.address),
                row(title: "Дата покупки", value: details.acquiredAt.map { format($0) }),
                row(title: "Связанный кредит", value: linkedAsset?.name)
            ].compactMap { $0 }
        case .cryptoWallet(let details):
            return [
                row(title: "Оценка", cash: details.estimatedValue),
                row(title: "Кошелек", value: details.walletName),
                row(title: "Сеть", value: details.network),
                row(title: "Адрес", value: details.walletAddress)
            ].compactMap { $0 }
        case .job(let details):
            return [
                row(title: "Работодатель", value: details.employerName),
                row(title: "Должность", value: details.position)
            ].compactMap { $0 }
        case .subscription(let details):
            return [
                row(title: "Сервис", value: details.serviceName)
            ].compactMap { $0 }
        case .custom(let details):
            return [
                row(title: "Оценка", cash: details.estimatedValue),
                row(title: "Заметка", value: details.note),
                row(title: "Ликвидный", value: yesNo(details.isLiquid))
            ].compactMap { $0 }
        }
    }

    private static func row(title: String, value: String?) -> AssetDetailMetadataRow? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }

        return AssetDetailMetadataRow(title: title, value: value)
    }

    private static func row(title: String, cash: Cash) -> AssetDetailMetadataRow {
        AssetDetailMetadataRow(
            title: title,
            value: cash.decimalValue.formattedCurrencyAmount(currency: cash.currency)
        )
    }

    private static func stateTitle(_ state: AssetState) -> String {
        switch state {
        case .active:
            return "Активен"
        case .archived:
            return "В архиве"
        case .deleted:
            return "Удален"
        }
    }

    private static func yesNo(_ value: Bool) -> String {
        value ? "Да" : "Нет"
    }

    private static func format(_ date: Date) -> String {
        date.russianMediumDateString()
    }

    private static func formatRate(_ rate: Decimal) -> String {
        rate.formattedNumber(maximumFractionDigits: 2)
    }
}
