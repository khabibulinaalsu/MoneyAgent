import Foundation
import SwiftData

@Model
final class CategoryEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var iconName: String
    var colorHEX: String
    
    init(id: UUID, name: String, iconName: String, colorHEX: String) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorHEX = colorHEX
    }
    
    convenience init(category: Category) {
        self.init(
            id: category.id,
            name: category.name,
            iconName: category.iconName,
            colorHEX: category.colorHEX
        )
    }
    
    func toDomain() -> Category {
        Category(
            id: id,
            name: name,
            iconName: iconName,
            colorHEX: colorHEX
        )
    }
}
