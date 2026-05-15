import Foundation

struct CustomAssetDetails: Encodable, Equatable {
    var estimatedValue: Cash
    var note: String
    var isLiquid: Bool
}
