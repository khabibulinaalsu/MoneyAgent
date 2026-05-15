import Foundation

protocol ChatBusinessLogic: AnyObject {
    func viewDidLoad()
    func sendMessage(text: String)
    func addAgent(name: String, serverURLString: String)
    func selectAgent(id: UUID)
    func skipInitialAgentSetup()
}

final class ChatInteractor: ChatBusinessLogic {
    private let dataManager: DataManager
    private let presenter: ChatPresentationLogic
    private let aiService: ChatAIService
    private let configurationStore: ChatAIConfigurationStore
    private var pendingMessage: Message?
    private var isSending = false

    init(
        dataManager: DataManager,
        presenter: ChatPresentationLogic,
        aiService: ChatAIService,
        configurationStore: ChatAIConfigurationStore
    ) {
        self.dataManager = dataManager
        self.presenter = presenter
        self.aiService = aiService
        self.configurationStore = configurationStore
    }

    func viewDidLoad() {
        Task {
            presenter.presentLoading()
            await loadMessages()
            await MainActor.run {
                presenter.presentAgents(
                    configurationStore.agents,
                    selectedID: configurationStore.selectedAgent?.id
                )

                if configurationStore.agents.isEmpty {
                    presenter.presentInitialAgentSetup()
                }
            }
        }
    }

    func sendMessage(text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            return
        }

        guard !isSending else {
            return
        }

        guard let agent = configurationStore.selectedAgent else {
            presenter.presentInitialAgentSetup()
            return
        }

        Task {
            do {
                isSending = true
                let message = Message(
                    id: UUID(),
                    text: trimmedText,
                    date: Date(),
                    sender: .user
                )
                try await dataManager.createMessage(message)
                try await processAIResponse(for: trimmedText, agent: agent)
            } catch {
                pendingMessage = nil
                presenter.present(error: error)
            }

            isSending = false
        }
    }

    func addAgent(name: String, serverURLString: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = serverURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedURL.isEmpty else {
            return
        }

        _ = configurationStore.addAgent(name: trimmedName, serverURLString: trimmedURL)
        presenter.presentAgents(
            configurationStore.agents,
            selectedID: configurationStore.selectedAgent?.id
        )

        Task {
            await loadMessages()
        }
    }

    func selectAgent(id: UUID) {
        configurationStore.selectAgent(id: id)
        presenter.presentAgents(
            configurationStore.agents,
            selectedID: configurationStore.selectedAgent?.id
        )
    }

    func skipInitialAgentSetup() {
        presenter.presentChatExitToStart()
    }

    private func processAIResponse(for text: String, agent: ChatAIAgent) async throws {
        let aiMessageID = UUID()
        let statuses = [
            "Обрабатываем сообщение",
            "Собираем данные",
            "Обрабатываем данные",
            "Получаем ответ"
        ]

        pendingMessage = Message(id: aiMessageID, text: statuses[0], date: Date(), sender: .ai)
        await loadMessages()

        do {
            let requirements = try await aiService.requirements(for: text, agent: agent)
            pendingMessage = Message(id: aiMessageID, text: statuses[1], date: Date(), sender: .ai)
            await loadMessages()

            let payload = try await makePayload(for: requirements)
            pendingMessage = Message(id: aiMessageID, text: statuses[2], date: Date(), sender: .ai)
            await loadMessages()

            pendingMessage = Message(id: aiMessageID, text: statuses[3], date: Date(), sender: .ai)
            await loadMessages()

            let answer = try await aiService.answer(for: text, payload: payload, agent: agent)
            let aiMessage = Message(id: aiMessageID, text: answer, date: Date(), sender: .ai)
            pendingMessage = nil
            try await dataManager.createMessage(aiMessage)
            await loadMessages(animatedMessageID: aiMessageID)
        } catch {
            pendingMessage = nil
            await loadMessages()
            presenter.presentRequestError(error)
        }
    }

    private func makePayload(for requirements: ChatAIRequirements) async throws -> ChatAIDataPayload {
        let requested = Set(requirements.requirements)
        let transactions = requested.contains("transactions")
            ? try await makeTransactionPayload(period: requirements.period)
            : nil
        let assets = requested.contains("assets")
            ? try await makeAssetPayload()
            : nil

        return ChatAIDataPayload(transactions: transactions, assets: assets)
    }

    private func makeTransactionPayload(period: String) async throws -> [ChatAITransactionPayload] {
        let categories = try await dataManager.fetchCategories()
        let categoryByID = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0.name) })

        return try await dataManager.fetchTransactions().filter { transaction in
            isTransaction(transaction, includedIn: period)
        }.map { transaction in
            ChatAITransactionPayload(
                id: transaction.id.uuidString,
                date: Date.posixYMDString(from: transaction.transactionDate),
                amount: transaction.cash.decimalValue,
                currency: transaction.cash.currency.rawValue,
                category: categoryByID[transaction.categoryID] ?? "Без категории",
                merchant: transaction.title.isEmpty ? nil : transaction.title,
                comment: transaction.note.isEmpty ? nil : transaction.note
            )
        }
    }

    private func makeAssetPayload() async throws -> [ChatAIAssetPayload] {
        let assets = try await dataManager.fetchAssets()

        return await assets.asyncMap { asset in
            let value = await asset.currentValue()
            return ChatAIAssetPayload(
                id: asset.id.uuidString,
                name: asset.name,
                type: asset.kind.aiTypeName,
                balance: value?.decimalValue,
                currency: (value?.currency ?? asset.valuationCurrency).rawValue,
                details: [
                    "state": String(describing: asset.state),
                    "section": asset.section.rawValue,
                    "includeInNetWorth": String(asset.includeInNetWorth)
                ]
            )
        }
    }

    private func isTransaction(_ transaction: Transaction, includedIn period: String) -> Bool {
        let now = Date()
        let calendar = Calendar.current

        if period == "all_history" {
            return true
        }

        if period.hasPrefix("last_"),
           let days = Int(period.replacingOccurrences(of: "last_", with: "")),
           let startDate = calendar.date(byAdding: .day, value: -days, to: now) {
            return transaction.transactionDate >= startDate
        }

        if period.hasPrefix("date_range:") {
            let components = period.split(separator: ":").map(String.init)
            guard components.count == 3 else {
                return true
            }

            guard let startDate = Date.posixYMDDate(from: components[1]),
                  let endDate = Date.posixYMDDate(from: components[2]) else {
                return true
            }

            return transaction.transactionDate >= startDate && transaction.transactionDate <= endDate
        }

        return true
    }

    private func loadMessages(animatedMessageID: UUID? = nil) async {
        do {
            let messages = try await dataManager.fetchMessages()
            presenter.present(data: ChatData(
                messages: messages,
                pendingMessage: pendingMessage,
                animatedMessageID: animatedMessageID
            ))
        } catch {
            presenter.present(error: error)
        }
    }
}

private extension AssetKind {
    var aiTypeName: String {
        switch self {
        case .cash:
            return "cash"
        case .bankAccount:
            return "bank_account"
        case .deposit:
            return "deposit"
        case .loan:
            return "loan"
        case .property:
            return "property"
        case .cryptoWallet:
            return "crypto_wallet"
        case .job:
            return "job"
        case .subscription:
            return "subscription"
        case .custom:
            return "custom"
        }
    }
}

private extension Array {
    func asyncMap<T>(_ transform: (Element) async -> T) async -> [T] {
        var values: [T] = []
        values.reserveCapacity(count)

        for element in self {
            values.append(await transform(element))
        }

        return values
    }
}
