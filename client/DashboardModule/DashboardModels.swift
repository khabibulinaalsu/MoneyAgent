import Foundation

struct DashboardData {
    let transactions: [Transaction]
    let categories: [Category]
    let assets: [Asset]
    let settings: ProfileSettings
}

enum DashboardViewState {
    case loading
    case content(DashboardViewModel)
    case error(String)
}

struct DashboardViewModel {
    let greetingText: String
    let snapshot: DashboardSnapshot

    static let empty = DashboardViewModel(
        greetingText: "",
        snapshot: .empty
    )
}

struct DashboardSnapshot {
    let totalCapitalFormatted: String
    let hasTransactionsToday: Bool
    let dailyBars: [DashboardBar]
    let expenseCategorySlices: [DashboardPieSlice]
    let incomeCategorySlices: [DashboardPieSlice]
    let netWorthTimeline: [DashboardNetWorthPoint]

    static let empty = DashboardSnapshot(
        totalCapitalFormatted: "0",
        hasTransactionsToday: false,
        dailyBars: [],
        expenseCategorySlices: [],
        incomeCategorySlices: [],
        netWorthTimeline: []
    )
}

struct DashboardBar: Identifiable {
    let id = UUID()
    let title: String
    let amount: Double
}

struct DashboardPieSlice: Identifiable {
    let id = UUID()
    let categoryName: String
    let amount: Double
    let colorHEX: String
}

struct DashboardNetWorthPoint: Identifiable {
    let id = UUID()
    let monthLabel: String
    let positiveAssets: Double
    let debts: Double
    let net: Double
}
