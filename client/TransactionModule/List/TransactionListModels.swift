import Foundation

struct TransactionListData {
    let transactions: [Transaction]
    let categories: [Category]
    let assets: [Asset]
}

enum TransactionListViewState {
    case loading
    case content([TransactionListSection])
    case empty
    case error(String)
}
