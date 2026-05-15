import Foundation

struct MessageUIModel: Identifiable {
    let id: UUID
    let text: String
    let timeText: String
    let isOutgoing: Bool
    let isLoading: Bool
    let shouldAnimateResponse: Bool
}

extension MessageUIModel {
    init(message: Message, isLoading: Bool = false, shouldAnimateResponse: Bool = false) {
        self.id = message.id
        self.text = message.text
        self.timeText = message.date.formattedTimeString()
        self.isOutgoing = message.sender == .user
        self.isLoading = isLoading
        self.shouldAnimateResponse = shouldAnimateResponse
    }
}
