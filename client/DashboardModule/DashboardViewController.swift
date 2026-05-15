import UIKit
import SwiftUI
import Charts
import Combine

final class DashboardViewController: UIViewController {
    private let interactor: DashboardBusinessLogic
    private let viewStore = DashboardViewStore()
    private let refreshControl = UIRefreshControl()

    init(interactor: DashboardBusinessLogic) {
        self.interactor = interactor
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        interactor.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        interactor.reload()
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Дашборды"

        let host = UIHostingController(rootView: DashboardRootView(viewStore: viewStore))
        addChild(host)
        view.addSubview(host.view)
        host.view.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        host.didMove(toParent: self)

        configurePullToRefreshIfNeeded(in: host.view)
    }

    private func configurePullToRefreshIfNeeded(in containerView: UIView) {
        DispatchQueue.main.async { [weak self] in
            guard
                let self,
                let scrollView = self.findScrollView(in: containerView),
                scrollView.refreshControl == nil
            else {
                return
            }

            self.refreshControl.addTarget(
                self,
                action: #selector(self.didPullToRefresh),
                for: .valueChanged
            )
            scrollView.refreshControl = self.refreshControl
        }
    }

    @objc
    private func didPullToRefresh() {
        interactor.reload()
    }

    private func findScrollView(in view: UIView) -> UIScrollView? {
        if let scrollView = view as? UIScrollView {
            return scrollView
        }

        for subview in view.subviews {
            if let scrollView = findScrollView(in: subview) {
                return scrollView
            }
        }

        return nil
    }
}

extension DashboardViewController: DashboardDisplayLogic {
    func display(state: DashboardViewState) {
        viewStore.apply(state: state)

        switch state {
        case .content, .error:
            if refreshControl.isRefreshing {
                refreshControl.endRefreshing()
            }
        case .loading:
            break
        }
    }
}

@MainActor
private final class DashboardViewStore: ObservableObject {
    @Published var greetingText: String = ""
    @Published var snapshot: DashboardSnapshot = .empty
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    func apply(state: DashboardViewState) {
        switch state {
        case .loading:
            isLoading = true
            errorMessage = nil
        case .content(let viewModel):
            greetingText = viewModel.greetingText
            snapshot = viewModel.snapshot
            isLoading = false
            errorMessage = nil
        case .error(let message):
            isLoading = false
            errorMessage = message
        }
    }
}

@MainActor
private struct DashboardRootView: View {
    @ObservedObject var viewStore: DashboardViewStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !viewStore.greetingText.isEmpty {
                    Text(viewStore.greetingText)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let errorMessage = viewStore.errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                totalCapitalCard
                dailyIncomeExpenseChart
                monthlyCategoryPies
                netWorthLines
            }
            .padding()
        }
        .overlay {
            if viewStore.isLoading {
                ProgressView()
            }
        }
    }

    private var totalCapitalCard: some View {
        cardContainer(title: "Общий капитал на сегодня") {
            Text(viewStore.snapshot.totalCapitalFormatted)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var dailyIncomeExpenseChart: some View {
        cardContainer(title: "Доходы и расходы за день") {
            if viewStore.snapshot.hasTransactionsToday {
                Chart(viewStore.snapshot.dailyBars) { item in
                    BarMark(
                        x: .value("Тип", item.title),
                        y: .value("Сумма", item.amount)
                    )
                    .foregroundStyle(item.title == "Доход" ? .green : .red)
                }
                .frame(height: 180)
            } else {
                Text("Нет транзакций за сегодня")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var monthlyCategoryPies: some View {
        cardContainer(title: "Категории за последний месяц") {
            pie(title: "Траты", slices: viewStore.snapshot.expenseCategorySlices)
            pie(title: "Доходы", slices: viewStore.snapshot.incomeCategorySlices)
        }
    }

    private func pie(title: String, slices: [DashboardPieSlice]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            if slices.isEmpty {
                Text("Нет данных")
                    .foregroundStyle(.secondary)
            } else {
                let sortedSlices = slices.sorted { $0.amount > $1.amount }
                let total = sortedSlices.reduce(0) { $0 + $1.amount }
                let topSlices = Array(sortedSlices.prefix(10))

                HStack(alignment: .top, spacing: 12) {
                    Chart(sortedSlices) { slice in
                        let percent = total > 0 ? (slice.amount / total) * 100 : 0

                        SectorMark(
                            angle: .value("Сумма", slice.amount),
                            innerRadius: .ratio(0.55)
                        )
                        .foregroundStyle(slice.color)
                        .annotation(position: .overlay) {
                            if percent > 3 {
                                Text("\(Int(percent.rounded()))%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .frame(width: 180, height: 180)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(topSlices.enumerated()), id: \.element.id) { index, slice in
                            let percent = total > 0 ? (slice.amount / total) * 100 : 0
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(slice.color)
                                    .frame(width: 8, height: 8)
                                Text("\(index + 1). \(slice.categoryName) \(Int(percent.rounded()))%")
                                    .font(.caption)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        }
    }

    private var netWorthLines: some View {
        cardContainer(title: "Чистый капитал") {
            Chart(viewStore.snapshot.netWorthTimeline) { item in
                LineMark(
                    x: .value("Месяц", item.monthLabel),
                    y: .value("Сумма", item.positiveAssets),
                    series: .value("Линия", "Активы")
                )
                .foregroundStyle(.green)

                LineMark(
                    x: .value("Месяц", item.monthLabel),
                    y: .value("Сумма", item.debts),
                    series: .value("Линия", "Долги")
                )
                .foregroundStyle(.orange)

                LineMark(
                    x: .value("Месяц", item.monthLabel),
                    y: .value("Сумма", item.net),
                    series: .value("Линия", "Разность")
                )
                .foregroundStyle(.blue)
            }
            .frame(height: 220)

            HStack(spacing: 12) {
                legend(color: .green, text: "Активы")
                legend(color: .orange, text: "Долги")
                legend(color: .blue, text: "Разность")
            }
            .font(.caption)
        }
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
        }
    }

    private func cardContainer<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

private extension DashboardPieSlice {
    var color: Color {
        Color(uiColor: UIColor(hex: colorHEX) ?? .systemGray)
    }
}
