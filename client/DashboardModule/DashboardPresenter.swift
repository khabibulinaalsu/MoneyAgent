import Foundation

@MainActor
protocol DashboardDisplayLogic: AnyObject {
    func display(state: DashboardViewState)
}

@MainActor
protocol DashboardPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: DashboardData)
    func present(error: Error)
}

@MainActor
final class DashboardPresenter: DashboardPresentationLogic {
    weak var view: DashboardDisplayLogic?

    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func presentLoading() {
        view?.display(state: .loading)
    }

    func present(data: DashboardData) {
        let calculator = DashboardCalculator(
            baseCurrency: data.settings.mainCurrency,
            rates: CurrencyRateProvider.defaultRates,
            calendar: calendar
        )

        let snapshot = calculator.makeSnapshot(
            transactions: data.transactions,
            categories: data.categories,
            assets: data.assets
        )

        view?.display(state: .content(DashboardViewModel(
            greetingText: Date.dashboardGreeting(name: data.settings.displayName),
            snapshot: snapshot
        )))
    }

    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить дашборды"))
    }
}

private struct DashboardCalculator {
    let baseCurrency: Currency
    let rates: [Currency: Decimal]
    let calendar: Calendar

    func makeSnapshot(transactions: [Transaction], categories: [Category], assets: [Asset]) -> DashboardSnapshot {
        let categoriesByID = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })

        let startOfToday = calendar.startOfDay(for: Date())
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? Date()
        let monthAgo = calendar.date(byAdding: .month, value: -1, to: Date()) ?? Date()

        let todayTransactions = transactions.filter {
            $0.transactionDate >= startOfToday && $0.transactionDate < startOfTomorrow
        }
        let monthTransactions = transactions.filter { $0.transactionDate >= monthAgo }

        let dailyIncome = todayTransactions
            .filter { $0.cash.minorUnits > 0 }
            .reduce(Decimal.zero) { $0 + converted($1.cash) }

        let dailyExpense = todayTransactions
            .filter { $0.cash.minorUnits < 0 }
            .reduce(Decimal.zero) { $0 + abs(converted($1.cash)) }

        let expenseSlices = categorySlices(
            from: monthTransactions.filter { $0.cash.minorUnits < 0 },
            categoriesByID: categoriesByID
        )
        let incomeSlices = categorySlices(
            from: monthTransactions.filter { $0.cash.minorUnits > 0 },
            categoriesByID: categoriesByID
        )

        let timeline = buildYearNetWorthTimeline(assets: assets)
        let totalCapital = currentNetWorth(assets: assets)

        return DashboardSnapshot(
            totalCapitalFormatted: totalCapital.formattedCurrencyAmount(currency: baseCurrency),
            hasTransactionsToday: !todayTransactions.isEmpty,
            dailyBars: [
                DashboardBar(title: "Доход", amount: NSDecimalNumber(decimal: dailyIncome).doubleValue),
                DashboardBar(title: "Расход", amount: NSDecimalNumber(decimal: dailyExpense).doubleValue)
            ],
            expenseCategorySlices: expenseSlices,
            incomeCategorySlices: incomeSlices,
            netWorthTimeline: timeline
        )
    }

    private func categorySlices(
        from transactions: [Transaction],
        categoriesByID: [UUID: Category]
    ) -> [DashboardPieSlice] {
        var totals: [UUID: Decimal] = [:]

        for transaction in transactions {
            totals[transaction.categoryID, default: .zero] += abs(converted(transaction.cash))
        }

        return totals.compactMap { categoryID, amount in
            let category = categoriesByID[categoryID]
            return DashboardPieSlice(
                categoryName: category?.name ?? "Без категории",
                amount: NSDecimalNumber(decimal: amount).doubleValue,
                colorHEX: category?.colorHEX ?? "#8E8E93"
            )
        }
    }

    private func buildYearNetWorthTimeline(assets: [Asset]) -> [DashboardNetWorthPoint] {
        let formatter = Date.shortRussianMonthFormatter
        let now = Date()
        var output: [DashboardNetWorthPoint] = []

        for offset in stride(from: 5, through: 0, by: -1) {
            guard let monthDate = calendar.date(byAdding: .month, value: -offset, to: now) else {
                continue
            }

            let monthStart = calendar.date(
                from: calendar.dateComponents([.year, .month], from: monthDate)
            ) ?? monthDate
            let referenceDate = offset == 0 ? now : monthStart

            var positiveAssets: Decimal = 0
            var debts: Decimal = 0

            for asset in assets where asset.isIncludedInNetWorth {
                let value = valueForMonth(asset: asset, referenceDate: referenceDate)
                if value >= 0 {
                    positiveAssets += value
                } else {
                    debts += abs(value)
                }
            }

            let net = positiveAssets - debts
            output.append(DashboardNetWorthPoint(
                monthLabel: formatter.string(from: monthStart),
                positiveAssets: NSDecimalNumber(decimal: positiveAssets).doubleValue,
                debts: NSDecimalNumber(decimal: debts).doubleValue,
                net: NSDecimalNumber(decimal: net).doubleValue
            ))
        }

        return output
    }

    private func currentNetWorth(assets: [Asset]) -> Decimal {
        var positiveAssets: Decimal = 0
        var debts: Decimal = 0

        for asset in assets where asset.isIncludedInNetWorth {
            let value = converted(currentCash(for: asset) ?? Cash(minor: 0, currency: baseCurrency))
            if value >= 0 {
                positiveAssets += value
            } else {
                debts += abs(value)
            }
        }

        return positiveAssets - debts
    }

    private func valueForMonth(asset: Asset, referenceDate: Date) -> Decimal {
        let currentValue = converted(currentCash(for: asset) ?? Cash(minor: 0, currency: baseCurrency))
        let futureDelta = asset.priceHistory
            .filter { $0.date > referenceDate }
            .reduce(Decimal.zero) { partial, point in
                partial + converted(point.priceDelta)
            }

        return currentValue - futureDelta
    }

    private func currentCash(for asset: Asset) -> Cash? {
        switch asset.kind {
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
        default:
            return nil
        }
    }

    private func converted(_ cash: Cash) -> Decimal {
        guard cash.currency != baseCurrency else {
            return cash.decimalValue
        }

        guard let fromUSD = rates[cash.currency],
              let toUSD = rates[baseCurrency],
              fromUSD != 0 else {
            return cash.decimalValue
        }

        let usd = cash.decimalValue / fromUSD
        return usd * toUSD
    }
}

private enum CurrencyRateProvider {
    // Значения: сколько единиц валюты за 1 USD.
    static let defaultRates: [Currency: Decimal] = [
        .usd: 1,
        .rub: 92,
        .euro: 0.92,
        .gbp: 0.79,
        .cny: 7.2,
        .btc: 0.000015,
        .eth: 0.00030,
        .usdt: 1
    ]
}
