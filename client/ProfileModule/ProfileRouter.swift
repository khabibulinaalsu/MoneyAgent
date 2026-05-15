import UIKit

@MainActor
protocol ProfileRoutingLogic: AnyObject {
    func routeToCurrencyPicker(
        selectedCurrency: Currency,
        currencies: [Currency],
        from viewController: UIViewController?
    )
    func routeToGoals(from viewController: UIViewController?)
    func routeToTheme(from viewController: UIViewController?)
    func routeToAbout(from viewController: UIViewController?)
}

@MainActor
final class ProfileRouter: ProfileRoutingLogic {
    weak var interactor: ProfileBusinessLogic?

    func routeToCurrencyPicker(
        selectedCurrency: Currency,
        currencies: [Currency],
        from viewController: UIViewController?
    ) {
        let alertController = UIAlertController(
            title: "Основная валюта",
            message: nil,
            preferredStyle: .actionSheet
        )

        currencies.forEach { currency in
            let titlePrefix = currency == selectedCurrency ? "✓ " : ""
            let action = UIAlertAction(
                title: "\(titlePrefix)\(currency.rawValue) · \(currency.symbol)",
                style: .default
            ) { [weak self] _ in
                self?.interactor?.selectCurrency(currency)
            }
            alertController.addAction(action)
        }

        alertController.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alertController.popoverPresentationController?.sourceView = viewController?.view
        alertController.popoverPresentationController?.sourceRect = CGRect(
            x: viewController?.view.bounds.midX ?? 0,
            y: viewController?.view.bounds.midY ?? 0,
            width: 0,
            height: 0
        )
        viewController?.present(alertController, animated: true)
    }

    func routeToGoals(from viewController: UIViewController?) {
        viewController?.navigationController?.pushViewController(
            ProfilePlaceholderViewController(
                title: "Цели",
                message: "Экран целей будет реализован позже."
            ),
            animated: true
        )
    }

    func routeToTheme(from viewController: UIViewController?) {
        viewController?.navigationController?.pushViewController(
            ProfilePlaceholderViewController(
                title: "Тема",
                message: "Выбор светлой, темной, системной, цветовых и кастомной темы будет реализован позже."
            ),
            animated: true
        )
    }

    func routeToAbout(from viewController: UIViewController?) {
        let dataManager = makeDataManager()
        let demoModeService = DemoModeService(dataManager: dataManager)

        viewController?.navigationController?.pushViewController(
            ProfileAboutViewController(
                viewModel: makeAboutViewModel(isDemoModeEnabled: demoModeService.isDemoModeEnabled),
                onDemoModeChanged: { isEnabled in
                    try await demoModeService.setDemoModeEnabled(isEnabled)
                }
            ),
            animated: true
        )
    }

    private func makeAboutViewModel(isDemoModeEnabled: Bool) -> ProfileAboutViewModel {
        let bundle = Bundle.main
        let version = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = bundle.infoDictionary?["CFBundleVersion"] as? String ?? "1"

        return ProfileAboutViewModel(
            title: "About",
            sections: [
                ProfileAboutSectionViewModel(title: "Приложение", rows: [
                    ProfileAboutRowViewModel(id: .staticInfo, title: "Название", accessory: .value("Money Agent")),
                    ProfileAboutRowViewModel(id: .staticInfo, title: "Версия", accessory: .value("\(version) (\(build))"))
                ]),
                ProfileAboutSectionViewModel(title: "Режим", rows: [
                    ProfileAboutRowViewModel(
                        id: .demoMode,
                        title: "Демо-режим",
                        accessory: .toggle(isOn: isDemoModeEnabled, isEnabled: true)
                    )
                ]),
                ProfileAboutSectionViewModel(title: "Разработка", rows: [
                    ProfileAboutRowViewModel(id: .staticInfo, title: "Разработчик", accessory: .value("Khabibulina")),
                    ProfileAboutRowViewModel(id: .staticInfo, title: "Платформа", accessory: .value("iOS"))
                ])
            ]
        )
    }

    private func makeDataManager() -> DataManager {
        do {
            return try DataManager()
        } catch {
            do {
                return try DataManager(isStoredInMemoryOnly: true)
            } catch {
                fatalError("Failed to create DataManager: \(error)")
            }
        }
    }
}

private final class ProfilePlaceholderViewController: UIViewController {
    private let screenTitle: String
    private let message: String

    init(title: String, message: String) {
        self.screenTitle = title
        self.message = message
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = screenTitle
        view.backgroundColor = .systemBackground

        let label = UILabel()
        label.text = message
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0

        view.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
    }
}
