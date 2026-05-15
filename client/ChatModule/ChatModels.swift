import Foundation

struct ChatData {
    let messages: [Message]
    let pendingMessage: Message?
    let animatedMessageID: UUID?

    init(messages: [Message], pendingMessage: Message? = nil, animatedMessageID: UUID? = nil) {
        self.messages = messages
        self.pendingMessage = pendingMessage
        self.animatedMessageID = animatedMessageID
    }
}

struct ChatSection {
    let title: String
    let messages: [MessageUIModel]
}

enum ChatViewState {
    case loading
    case content([ChatSection])
    case empty
    case error(String)
}

enum ChatAlertKind {
    case server
    case neuralNetwork
}
