import UIKit

@MainActor
protocol TransactionListDisplayLogic: AnyObject {
    func display(state: TransactionListViewState)
}

@MainActor
protocol TransactionListPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: TransactionListData)
    func presentAdd()
    func presentDetail(id: UUID)
    func present(error: Error)
}

@MainActor
final class TransactionListPresenter: TransactionListPresentationLogic {
    weak var view: TransactionListDisplayLogic?
    
    private let calendar: Calendar
    private let router: TransactionListRoutingLogic
    
    init(
        calendar: Calendar = .current,
        router: TransactionListRoutingLogic
    ) {
        self.calendar = calendar
        self.router = router
    }
    
    func presentLoading() {
        view?.display(state: .loading)
    }
    
    func present(data: TransactionListData) {
        guard !data.transactions.isEmpty else {
            view?.display(state: .empty)
            return
        }
        
        let categoriesByID = Dictionary(uniqueKeysWithValues: data.categories.map { ($0.id, $0) })
        let assetsByID = Dictionary(uniqueKeysWithValues: data.assets.map { ($0.id, $0) })
        let transactionsByDay = Dictionary(grouping: data.transactions) { transaction in
            calendar.startOfDay(for: transaction.transactionDate)
        }
        
        let sections = transactionsByDay
            .keys
            .sorted(by: >)
            .map { date in
                let transactions = transactionsByDay[date, default: []]
                    .sorted { $0.transactionDate > $1.transactionDate }
                let cells = transactions.map { transaction in
                    TransactionCellModel(
                        transaction: transaction,
                        category: categoriesByID[transaction.categoryID] ?? fallbackCategory,
                        sourceAssetName: assetsByID[transaction.assetID]?.name ?? "Ассет",
                        destinationAssetName: destinationAssetName(for: transaction, assetsByID: assetsByID)
                    )
                }
                
                return TransactionListSection(title: date.toSectionString(), cells: cells)
            }
        
        view?.display(state: sections.isEmpty ? .empty : .content(sections))
    }
    
    func presentAdd() {
        router.routeToAdd(from: view as? TransactionListViewController)
    }
    
    func presentDetail(id: UUID) {
        router.routeToDetail(transactionID: id, from: view as? UIViewController)
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить транзакции"))
    }
    
    private var fallbackCategory: Category {
        Category(
            id: UUID(),
            name: "Без категории",
            iconName: "questionmark.circle",
            colorHEX: "#8E8E93"
        )
    }
    
    private func destinationAssetName(for transaction: Transaction, assetsByID: [UUID: Asset]) -> String {
        switch transaction.type {
        case .operation:
            return "Ассет"
        case .transfer(let destinationAssetID, _):
            return assetsByID[destinationAssetID]?.name ?? "Ассет"
        }
    }
}
