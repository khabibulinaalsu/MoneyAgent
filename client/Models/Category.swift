import Foundation
import UIKit

struct Category: Identifiable {
    let id: UUID
    let name: String
    let iconName: String
    let colorHEX: String
}

struct CategoryUIModel: Identifiable {
    let id: UUID
    let name: String
    let iconName: String
    let color: UIColor
}

extension CategoryUIModel {
    init(category: Category) {
        self.id = category.id
        self.name = category.name
        self.iconName = category.iconName
        self.color = UIColor(hex: category.colorHEX) ?? .systemGray
    }
}
