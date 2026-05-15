import UIKit

@MainActor
protocol CapitalListDisplayLogic: AnyObject {
    func display(state: CapitalListViewState)
}

@MainActor
protocol CapitalListPresentationLogic: AnyObject {
    func presentLoading()
    func present(data: CapitalListData)
    func presentAdd()
    func presentDetail(id: UUID)
    func present(error: Error)
}

@MainActor
final class CapitalListPresenter: CapitalListPresentationLogic {
    weak var view: CapitalListDisplayLogic?
    
    private let router: CapitalListRoutingLogic
    
    init(router: CapitalListRoutingLogic) {
        self.router = router
    }
    
    func presentLoading() {
        view?.display(state: .loading)
    }
    
    func present(data: CapitalListData) {
        guard !data.items.isEmpty else {
            view?.display(state: .empty(data.selectedFilter))
            return
        }
        
        view?.display(state: .content(CapitalListUIModel(
            summary: makeSummary(from: data.items),
            sections: makeSections(from: data.items),
            selectedFilter: data.selectedFilter
        )))
    }
    
    func presentAdd() {
        router.routeToAdd(from: view as? CapitalListViewController)
    }

    func presentDetail(id: UUID) {
        router.routeToDetail(assetID: id, from: view as? UIViewController)
    }
    
    func present(error: Error) {
        view?.display(state: .error("Не удалось загрузить ассеты"))
    }
    
    private func makeSummary(from items: [CapitalAssetListItem]) -> CapitalSummaryUIModel {
        let totals = items.reduce(into: [Currency: Int64]()) { result, item in
            guard
                item.asset.isIncludedInNetWorth,
                let currentValue = item.currentValue
            else {
                return
            }
            
            result[currentValue.currency, default: 0] += currentValue.minorUnits
        }
        
        let amountText = totals
            .keys
            .sorted { $0.rawValue < $1.rawValue }
            .map { currency in
                Cash(minor: totals[currency, default: 0], currency: currency)
                    .decimalValue
                    .formattedCurrencyAmount(currency: currency)
            }
            .joined(separator: " · ")
        
        return CapitalSummaryUIModel(
            title: "Капитал",
            amountText: amountText.isEmpty ? "Нет оценки" : amountText
        )
    }

    private func makeSections(from items: [CapitalAssetListItem]) -> [CapitalAssetSectionUIModel] {
        let itemsBySection = Dictionary(grouping: items) { $0.asset.section }

        return AssetSection.allCases
            .sorted { $0.sortIndex < $1.sortIndex }
            .compactMap { section in
                guard let sectionItems = itemsBySection[section], !sectionItems.isEmpty else {
                    return nil
                }

                let cells = sectionItems
                    .sorted {
                        $0.asset.name.localizedCaseInsensitiveCompare($1.asset.name) == .orderedAscending
                    }
                    .map(CapitalAssetCellUIModel.init)

                return CapitalAssetSectionUIModel(id: section, title: section.title, cells: cells)
            }
    }
}
