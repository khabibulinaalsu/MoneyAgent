import Foundation

struct Message: Identifiable {
    let id: UUID
    let text: String
    let date: Date
    let sender: Sender
}

enum Sender: String {
    case ai
    case user
}
