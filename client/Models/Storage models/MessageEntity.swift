import Foundation
import SwiftData

@Model
final class MessageEntity {
    @Attribute(.unique) var id: UUID
    var text: String
    var date: Date
    var senderRawValue: String
    
    init(id: UUID, text: String, date: Date, senderRawValue: String) {
        self.id = id
        self.text = text
        self.date = date
        self.senderRawValue = senderRawValue
    }
    
    convenience init(message: Message) {
        self.init(
            id: message.id,
            text: message.text,
            date: message.date,
            senderRawValue: message.sender.rawValue
        )
    }
    
    func toDomain() -> Message? {
        guard let sender = Sender(rawValue: senderRawValue) else {
            return nil
        }
        
        return Message(
            id: id,
            text: text,
            date: date,
            sender: sender
        )
    }
}
