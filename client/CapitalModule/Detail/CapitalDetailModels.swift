import Foundation

struct CapitalDetailData {
    let asset: Asset
    let currentValue: Cash?
    let linkedAsset: Asset?
}

enum CapitalDetailViewState {
    case loading
    case content(AssetDetailModel)
    case archived
    case unarchived
    case deleted
    case error(String)
}
