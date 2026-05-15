import Foundation

struct TransactionDetailData {
    let transaction: Transaction
    let category: Category?
    let sourceAsset: Asset?
    let destinationAsset: Asset?
}

enum TransactionDetailViewState {
    case loading
    case content(TransactionDetailModel)
    case edit(UUID)
    case deleted
    case error(String)
}
