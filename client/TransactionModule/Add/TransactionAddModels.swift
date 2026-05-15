import Foundation

enum TransactionAddMode: Int, CaseIterable {
    case expense
    case income
    case transfer
}

struct TransactionAddData {
    let assets: [TransactionAddAssetOption]
    let categories: [TransactionAddCategoryOption]
    let form: TransactionAddFormModel?
    let navigationTitle: String
}

struct TransactionAddAssetOption {
    let id: UUID
    let title: String
    let menuTitle: String
}

struct TransactionAddCategoryOption {
    let id: UUID
    let name: String
    let iconName: String
    let colorHEX: String
}

struct TransactionAddFormModel {
    let title: String
    let amountText: String
    let destinationAmountText: String?
    let mode: TransactionAddMode
    let sourceAssetID: UUID
    let destinationAssetID: UUID?
    let categoryID: UUID
    let date: Date
    let note: String
}

struct TransactionAddAutocompleteModel {
    let amountText: String
    let destinationAmountText: String?
    let mode: TransactionAddMode
    let sourceAssetID: UUID
    let destinationAssetID: UUID?
    let categoryID: UUID
    let note: String
}

struct TransactionAddSaveRequest {
    let title: String
    let amount: Decimal
    let destinationAmount: Decimal?
    let mode: TransactionAddMode
    let sourceAssetID: UUID
    let destinationAssetID: UUID?
    let categoryID: UUID
    let date: Date
    let note: String
}

struct CategoryDraft {
    let name: String
    let iconName: String
    let colorHEX: String
}

struct CategoryEditorModel {
    let id: UUID?
    let name: String
    let iconName: String
    let colorHEX: String
}

struct TransactionAddScannedCodeModel {
    let titleText: String?
    let amountText: String?
    let mode: TransactionAddMode?
    let sourceAssetID: UUID?
    let categoryID: UUID?
    let date: Date?
    let noteText: String
}

enum TransactionAddViewState {
    case loading
    case content(TransactionAddData)
    case scannedCode(TransactionAddScannedCodeModel)
    case autocomplete(TransactionAddAutocompleteModel)
    case saved
    case error(String)
}

extension TransactionAddAssetOption {
    init(asset: Asset) {
        self.id = asset.id
        self.title = asset.name
        self.menuTitle = "\(asset.name) · \(asset.valuationCurrency.rawValue)"
    }
}

extension TransactionAddCategoryOption {
    init(category: Category) {
        self.id = category.id
        self.name = category.name
        self.iconName = category.iconName
        self.colorHEX = category.colorHEX
    }
}

extension CategoryEditorModel {
    init(category: Category) {
        self.id = category.id
        self.name = category.name
        self.iconName = category.iconName
        self.colorHEX = category.colorHEX
    }
    
    init(category: TransactionAddCategoryOption) {
        self.id = category.id
        self.name = category.name
        self.iconName = category.iconName
        self.colorHEX = category.colorHEX
    }
}
