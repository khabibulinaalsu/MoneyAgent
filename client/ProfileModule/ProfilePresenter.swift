import UIKit

@MainActor
protocol ProfileDisplayLogic: AnyObject {
    func display(state: ProfileViewState)
}

@MainActor
protocol ProfilePresentationLogic: AnyObject {
    func present(profile: ProfileData)
    func presentEditOptions(hasAvatar: Bool)
    func presentNameRequest()
    func presentCurrencyPicker(selectedCurrency: Currency, currencies: [Currency])
    func presentPinPrompt(hasExistingPin: Bool)
    func presentPinDeletePrompt()
    func presentGoals()
    func presentTheme()
    func presentAbout()
    func presentMessage(_ message: String)
    func presentError(message: String)
}

@MainActor
final class ProfilePresenter: ProfilePresentationLogic {
    weak var view: ProfileDisplayLogic?
    
    private let router: ProfileRoutingLogic
    
    init(router: ProfileRoutingLogic) {
        self.router = router
    }
    
    func present(profile: ProfileData) {
        let displayName = profile.settings.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasPin = profile.authConfiguration?.pinCode != nil
        let isBiometryAvailable = profile.biometryKind != .none
        let isBiometryEnabled = profile.authConfiguration?.isBiometryEnabled == true
        
        let securityRows = [
            ProfileRowViewModel(
                id: .changePin,
                title: hasPin ? "Сменить пинкод" : "Создать пинкод",
                subtitle: nil,
                iconName: "lock.rotation",
                accessory: .disclosure
            )
        ] + (hasPin ? [
            ProfileRowViewModel(
                id: .deletePin,
                title: "Удалить пинкод",
                subtitle: "Вход по биометрии будет выключен",
                iconName: "lock.slash",
                accessory: .disclosure
            )
        ] : []) + [
            ProfileRowViewModel(
                id: .biometry,
                title: "Вход по биометрии",
                subtitle: isBiometryAvailable ? profile.biometryKind.title : "Недоступно на устройстве",
                iconName: profile.biometryKind.iconName,
                accessory: .toggle(isOn: isBiometryEnabled, isEnabled: hasPin && isBiometryAvailable)
            )
        ]
        
        let sections = [
            ProfileSectionViewModel(title: nil, rows: [
                ProfileRowViewModel(
                    id: .goals,
                    title: "Цели",
                    subtitle: "Финансовые цели и прогресс",
                    iconName: "target",
                    accessory: .disclosure
                ),
                ProfileRowViewModel(
                    id: .mainCurrency,
                    title: "Основная валюта",
                    subtitle: "Для аналитики и пересчета балансов",
                    iconName: "dollarsign.circle",
                    accessory: .value("\(profile.settings.mainCurrency.rawValue) · \(profile.settings.mainCurrency.symbol)")
                )
            ]),
            ProfileSectionViewModel(title: "Приложение", rows: [
                ProfileRowViewModel(
                    id: .theme,
                    title: "Тема",
                    subtitle: "Светлая, темная, цветовые и кастомная",
                    iconName: "paintpalette",
                    accessory: .value(profile.settings.selectedThemeTitle)
                ),
                ProfileRowViewModel(
                    id: .iCloudSync,
                    title: "Синхронизация iCloud",
                    subtitle: "Сервис синхронизации будет подключен позже",
                    iconName: "icloud",
                    accessory: .toggle(isOn: profile.settings.isICloudSyncEnabled, isEnabled: true)
                )
            ]),
            ProfileSectionViewModel(title: "Безопасность", rows: securityRows),
            ProfileSectionViewModel(title: "Информация", rows: [
                ProfileRowViewModel(
                    id: .about,
                    title: "About",
                    subtitle: "Версия, разработчик и информация о приложении",
                    iconName: "info.circle",
                    accessory: .disclosure
                )
            ])
        ]
        
        view?.display(state: .content(ProfileViewModel(
            avatarData: profile.avatarData,
            displayName: displayName?.isEmpty == false ? displayName! : "Пользователь",
            sections: sections
        )))
    }
    
    func presentEditOptions(hasAvatar: Bool) {
        view?.display(state: .editOptions(ProfileEditOptionsViewModel(
            title: "Редактировать профиль",
            editNameTitle: "Изменить имя",
            chooseAvatarTitle: "Выбрать аватарку",
            removeAvatarTitle: hasAvatar ? "Удалить аватарку" : nil,
            cancelTitle: "Отмена"
        )))
    }
    
    func presentNameRequest() {
        view?.display(state: .namePrompt(ProfileNamePromptViewModel(
            title: "Как вас зовут?",
            message: "Имя будет отображаться в профиле.",
            placeholder: "Имя",
            saveTitle: "Сохранить",
            laterTitle: "Позже"
        )))
    }
    
    func presentCurrencyPicker(selectedCurrency: Currency, currencies: [Currency]) {
        router.routeToCurrencyPicker(
            selectedCurrency: selectedCurrency,
            currencies: currencies,
            from: view as? UIViewController
        )
    }
    
    func presentPinPrompt(hasExistingPin: Bool) {
        view?.display(state: .pinPrompt(ProfilePinPromptViewModel(
            title: hasExistingPin ? "Сменить пинкод" : "Создать пинкод",
            message: hasExistingPin
                ? "Введите старый пинкод, затем новый 4-значный пинкод и повторите его."
                : "Введите новый 4-значный пинкод и повторите его.",
            oldPlaceholder: hasExistingPin ? "Старый пинкод" : nil,
            firstPlaceholder: "Новый пинкод",
            secondPlaceholder: "Повторите пинкод",
            saveTitle: "Сохранить",
            cancelTitle: "Отмена"
        )))
    }
    
    func presentPinDeletePrompt() {
        view?.display(state: .pinDeletePrompt(ProfilePinDeletePromptViewModel(
            title: "Удалить пинкод?",
            message: "Введите текущий пинкод. После удаления приложение больше не будет запрашивать пинкод при запуске, а вход по биометрии будет выключен.",
            oldPlaceholder: "Старый пинкод",
            deleteTitle: "Удалить",
            cancelTitle: "Отмена"
        )))
    }
    
    func presentGoals() {
        router.routeToGoals(from: view as? UIViewController)
    }
    
    func presentTheme() {
        router.routeToTheme(from: view as? UIViewController)
    }
    
    func presentAbout() {
        router.routeToAbout(from: view as? UIViewController)
    }
    
    func presentMessage(_ message: String) {
        view?.display(state: .message(message))
    }
    
    func presentError(message: String) {
        view?.display(state: .error(message))
    }
}
