import Foundation

@MainActor
protocol ChatDisplayLogic: AnyObject {
    func display(state: ChatViewState)
    func displayInitialAgentSetup()
    func displayAgents(_ agents: [ChatAIAgent], selectedID: UUID?)
    func displayAlert(kind: ChatAlertKind)
    func displayChatExitToStart()
}

@MainActor
protocol ChatPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: ChatData)
    func present(error: Error)
    func presentInitialAgentSetup()
    func presentAgents(_ agents: [ChatAIAgent], selectedID: UUID?)
    func presentRequestError(_ error: Error)
    func presentChatExitToStart()
}

@MainActor
final class ChatPresenter: ChatPresentationLogic {
    weak var view: ChatDisplayLogic?
    private let calendar: Calendar
    
    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }
    
    func presentLoading() {
        view?.display(state: .loading)
    }
    
    func present(data: ChatData) {
        guard !data.messages.isEmpty else {
            view?.display(state: .empty)
            return
        }
        
        var displayMessages = data.messages
        let pendingMessageID = data.pendingMessage?.id
        if let pendingMessage = data.pendingMessage {
            displayMessages.append(pendingMessage)
        }

        let messagesByDay = Dictionary(grouping: displayMessages) { message in
            calendar.startOfDay(for: message.date)
        }
        
        let sections = messagesByDay
            .keys
            .sorted()
            .map { date in
                let messages = messagesByDay[date, default: []]
                    .sorted { $0.date < $1.date }
                    .map { message in
                        MessageUIModel(
                            message: message,
                            isLoading: message.id == pendingMessageID,
                            shouldAnimateResponse: message.id == data.animatedMessageID
                        )
                    }
                
                return ChatSection(
                    title: date.toChatSectionString(),
                    messages: messages
                )
            }
        
        view?.display(state: .content(sections))
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить сообщения"))
    }

    func presentInitialAgentSetup() {
        view?.displayInitialAgentSetup()
    }

    func presentAgents(_ agents: [ChatAIAgent], selectedID: UUID?) {
        view?.displayAgents(agents, selectedID: selectedID)
    }

    func presentRequestError(_ error: Error) {
        guard let serviceError = error as? ChatAIServiceError else {
            view?.displayAlert(kind: .server)
            return
        }

        switch serviceError {
        case .neuralNetwork:
            view?.displayAlert(kind: .neuralNetwork)
        case .invalidServerURL, .server:
            view?.displayAlert(kind: .server)
        }
    }

    func presentChatExitToStart() {
        view?.displayChatExitToStart()
    }
}
