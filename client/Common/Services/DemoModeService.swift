import Foundation

protocol DemoModeStateStoring: AnyObject {
    var isDemoModeEnabled: Bool { get set }
}

final class UserDefaultsDemoModeStateStore: DemoModeStateStoring {
    private let key = "app.demoMode.enabled"
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var isDemoModeEnabled: Bool {
        get { userDefaults.bool(forKey: key) }
        set { userDefaults.set(newValue, forKey: key) }
    }
}

final class DemoModeService {
    private let dataManager: DataManager
    private let stateStore: DemoModeStateStoring

    init(
        dataManager: DataManager,
        stateStore: DemoModeStateStoring = UserDefaultsDemoModeStateStore()
    ) {
        self.dataManager = dataManager
        self.stateStore = stateStore
    }

    var isDemoModeEnabled: Bool {
        stateStore.isDemoModeEnabled
    }

    func setDemoModeEnabled(_ isEnabled: Bool) async throws {
        try await dataManager.deleteAllData()

        if isEnabled {
            let seed = DemoSeedFactory.makeLastSixMonthsData()

            for category in seed.categories {
                try await dataManager.createCategory(category)
            }

            for asset in seed.assets {
                try await dataManager.createAsset(asset)
            }

            for transaction in seed.transactions {
                try await dataManager.createTransaction(transaction)
            }

            for message in seed.messages {
                try await dataManager.createMessage(message)
            }
        }

        stateStore.isDemoModeEnabled = isEnabled
    }
}

private enum DemoSeedFactory {
    struct ExpenseTemplate {
        let title: String
        let category: Category
        let baseMinor: Int64
        let spreadMinor: Int64
        let assetID: UUID
    }

    static func makeLastSixMonthsData() -> (
        categories: [Category],
        assets: [Asset],
        transactions: [Transaction],
        messages: [Message]
    ) {
        let food = Category(id: UUID(), name: "Еда", iconName: "cart.fill", colorHEX: "#FF9500")
        let cafe = Category(id: UUID(), name: "Кафе", iconName: "cup.and.saucer.fill", colorHEX: "#A15C38")
        let transport = Category(id: UUID(), name: "Транспорт", iconName: "tram.fill", colorHEX: "#5856D6")
        let home = Category(id: UUID(), name: "Дом", iconName: "house.fill", colorHEX: "#64D2FF")
        let health = Category(id: UUID(), name: "Здоровье", iconName: "cross.case.fill", colorHEX: "#FF2D55")
        let entertainment = Category(id: UUID(), name: "Развлечения", iconName: "play.rectangle.fill", colorHEX: "#AF52DE")
        let salary = Category(id: UUID(), name: "Работа", iconName: "briefcase.fill", colorHEX: "#34C759")
        let transfer = Category(id: UUID(), name: "Переводы", iconName: "arrow.left.arrow.right.circle.fill", colorHEX: "#30B0C7")

        let mainAccount = Asset(
            id: UUID(),
            state: .active,
            name: "Основной счет",
            iconName: "banknote.fill",
            kind: .bankAccount(BankAccountDetails(
                balance: Cash(minor: 0, currency: .rub),
                bankName: "Т-Банк",
                accountNumberLastDigits: "1290"
            )),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: true,
            includeInNetWorth: true
        )

        let card = Asset(
            id: UUID(),
            state: .active,
            name: "Карта расходов",
            iconName: "creditcard.fill",
            kind: .bankAccount(BankAccountDetails(
                balance: Cash(minor: 0, currency: .rub),
                bankName: "Альфа",
                accountNumberLastDigits: "7788"
            )),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: true,
            includeInNetWorth: true
        )

        let cash = Asset(
            id: UUID(),
            state: .active,
            name: "Наличные",
            iconName: "rublesign.circle.fill",
            kind: .cash(CashAssetDetails(balance: Cash(minor: 0, currency: .rub))),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: true,
            includeInNetWorth: true
        )

        let savings = Asset(
            id: UUID(),
            state: .active,
            name: "Накопительный счет",
            iconName: "building.columns.fill",
            kind: .bankAccount(BankAccountDetails(
                balance: Cash(minor: 0, currency: .rub),
                bankName: "Сбер",
                accountNumberLastDigits: "5581"
            )),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: true,
            includeInNetWorth: true
        )

        let propertyID = UUID()
        let mortgageID = UUID()

        let property = Asset(
            id: propertyID,
            state: .active,
            name: "Квартира",
            iconName: "house.fill",
            kind: .property(PropertyDetails(
                estimatedValue: Cash(minor: 12_300_000_00, currency: .rub),
                propertyType: "Жилая недвижимость",
                address: "Москва",
                acquiredAt: Calendar.current.date(byAdding: .year, value: -2, to: Date()),
                linkedLoanID: mortgageID
            )),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: false,
            includeInNetWorth: true
        )

        let mortgage = Asset(
            id: mortgageID,
            state: .active,
            name: "Ипотека",
            iconName: "minus.circle.fill",
            kind: .loan(LoanDetails(
                initialDebt: Cash(minor: 8_000_000_00, currency: .rub),
                remainingDebt: Cash(minor: 7_350_000_00, currency: .rub),
                lenderName: "Сбер",
                annualInterestRate: 9.1,
                linkedPropertyID: propertyID
            )),
            valuationCurrency: .rub,
            regularCashflows: [],
            canAddManualTransaction: false,
            includeInNetWorth: true
        )

        let templates = [
            ExpenseTemplate(title: "Продукты", category: food, baseMinor: 95_000, spreadMinor: 340_000, assetID: card.id),
            ExpenseTemplate(title: "Кофе", category: cafe, baseMinor: 260_00, spreadMinor: 250_00, assetID: card.id),
            ExpenseTemplate(title: "Транспорт", category: transport, baseMinor: 300_00, spreadMinor: 650_00, assetID: card.id),
            ExpenseTemplate(title: "Дом", category: home, baseMinor: 1_400_00, spreadMinor: 6_600_00, assetID: mainAccount.id),
            ExpenseTemplate(title: "Аптека", category: health, baseMinor: 400_00, spreadMinor: 2_400_00, assetID: card.id),
            ExpenseTemplate(title: "Развлечения", category: entertainment, baseMinor: 700_00, spreadMinor: 6_800_00, assetID: card.id)
        ]

        let now = Date()
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .month, value: -6, to: now) ?? now
        var day = calendar.startOfDay(for: startDate)
        let endDay = calendar.startOfDay(for: now)

        var transactions: [Transaction] = []
        var dayIndex = 0

        while day <= endDay {
            let dayOfMonth = calendar.component(.day, from: day)
            let weekDay = calendar.component(.weekday, from: day)

            if dayOfMonth == 5 {
                transactions.append(makeOperation(
                    title: "Зарплата",
                    amountMinor: 185_000_00,
                    categoryID: salary.id,
                    date: day,
                    assetID: mainAccount.id,
                    timeOffsetMinutes: 9 * 60 + 30
                ))
            }

            if dayOfMonth == 20 {
                transactions.append(makeOperation(
                    title: "Фриланс",
                    amountMinor: 42_000_00,
                    categoryID: salary.id,
                    date: day,
                    assetID: mainAccount.id,
                    timeOffsetMinutes: 14 * 60 + 20
                ))
            }

            if dayOfMonth == 10 {
                transactions.append(makeOperation(
                    title: "Аренда/ипотека",
                    amountMinor: -67_000_00,
                    categoryID: home.id,
                    date: day,
                    assetID: mainAccount.id,
                    timeOffsetMinutes: 11 * 60 + 10
                ))
            }

            if weekDay == 2 {
                transactions.append(makeTransfer(
                    title: "Пополнение карты",
                    sourceAmountMinor: -22_000_00,
                    destinationAmountMinor: 22_000_00,
                    categoryID: transfer.id,
                    date: day,
                    sourceAssetID: mainAccount.id,
                    destinationAssetID: card.id,
                    timeOffsetMinutes: 8 * 60 + 45
                ))
            }

            if weekDay == 7 {
                transactions.append(makeTransfer(
                    title: "Снятие наличных",
                    sourceAmountMinor: -4_000_00,
                    destinationAmountMinor: 4_000_00,
                    categoryID: transfer.id,
                    date: day,
                    sourceAssetID: card.id,
                    destinationAssetID: cash.id,
                    timeOffsetMinutes: 12 * 60 + 25
                ))
            }

            let dailyExpenseCount = 2 + (dayIndex % 3)
            for expenseIndex in 0..<dailyExpenseCount {
                let template = templates[(dayIndex + expenseIndex) % templates.count]
                let spread = max(template.spreadMinor, 1)
                let offsetSeed = Int64(dayIndex * 53 + expenseIndex * 17)
                let amount = -(template.baseMinor + (offsetSeed % spread))

                transactions.append(makeOperation(
                    title: template.title,
                    amountMinor: amount,
                    categoryID: template.category.id,
                    date: day,
                    assetID: template.assetID,
                    timeOffsetMinutes: 8 * 60 + (expenseIndex * 140)
                ))
            }

            if dayOfMonth == 1 {
                transactions.append(makeTransfer(
                    title: "В накопления",
                    sourceAmountMinor: -35_000_00,
                    destinationAmountMinor: 35_000_00,
                    categoryID: transfer.id,
                    date: day,
                    sourceAssetID: mainAccount.id,
                    destinationAssetID: savings.id,
                    timeOffsetMinutes: 19 * 60 + 5
                ))
            }

            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day) else {
                break
            }
            day = nextDay
            dayIndex += 1
        }

        let messages = makeMessages(startDate: startDate, now: now)

        return (
            categories: [food, cafe, transport, home, health, entertainment, salary, transfer],
            assets: [mainAccount, card, cash, savings, property, mortgage],
            transactions: transactions.sorted { $0.transactionDate < $1.transactionDate },
            messages: messages
        )
    }

    static func makeOperation(
        title: String,
        amountMinor: Int64,
        categoryID: UUID,
        date: Date,
        assetID: UUID,
        timeOffsetMinutes: Int
    ) -> Transaction {
        let transactionDate = date.addingTimeInterval(TimeInterval(max(timeOffsetMinutes, 0) * 60))

        return Transaction(
            id: UUID(),
            title: title,
            note: "",
            cash: Cash(minor: amountMinor, currency: .rub),
            categoryID: categoryID,
            tags: [],
            transactionDate: transactionDate,
            assetID: assetID,
            type: .operation,
            createdAt: transactionDate,
            updatedAt: transactionDate,
            source: .manual,
            isHidden: false
        )
    }

    static func makeTransfer(
        title: String,
        sourceAmountMinor: Int64,
        destinationAmountMinor: Int64,
        categoryID: UUID,
        date: Date,
        sourceAssetID: UUID,
        destinationAssetID: UUID,
        timeOffsetMinutes: Int
    ) -> Transaction {
        let transactionDate = date.addingTimeInterval(TimeInterval(max(timeOffsetMinutes, 0) * 60))

        return Transaction(
            id: UUID(),
            title: title,
            note: "",
            cash: Cash(minor: sourceAmountMinor, currency: .rub),
            categoryID: categoryID,
            tags: [],
            transactionDate: transactionDate,
            assetID: sourceAssetID,
            type: .transfer(
                destiationAssetID: destinationAssetID,
                destiationCash: Cash(minor: destinationAmountMinor, currency: .rub)
            ),
            createdAt: transactionDate,
            updatedAt: transactionDate,
            source: .manual,
            isHidden: false
        )
    }

    static func makeMessages(startDate: Date, now: Date) -> [Message] {
        let calendar = Calendar.current
        let milestones = [
            (165, Sender.ai, "Привет! Это демо-режим: здесь сгенерированы данные за последние 6 месяцев."),
            (164, Sender.user, "Покажи самые крупные траты за месяц."),
            (164, Sender.ai, "Самые крупные траты обычно: жилье, переводы в накопления и продукты."),
            (120, Sender.user, "Сколько я трачу на транспорт?"),
            (120, Sender.ai, "В среднем 300-900 ₽ в день, пики заметны в будни."),
            (80, Sender.user, "Какая динамика по расходам с начала года?"),
            (79, Sender.ai, "Расходы стабильные, основные колебания на развлечения и дом."),
            (35, Sender.user, "Есть ли регулярные платежи?"),
            (35, Sender.ai, "Да, в демо есть ежемесячный платеж 10-го числа и переводы в накопления 1-го числа."),
            (5, Sender.user, "Оставим это как рабочий демо-сценарий.")
        ]

        return milestones.compactMap { offset, sender, text in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: now) else {
                return nil
            }
            let boundedDay = max(day, startDate)
            return Message(id: UUID(), text: text, date: boundedDay, sender: sender)
        }.sorted { $0.date < $1.date }
    }
}
