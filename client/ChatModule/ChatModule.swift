import UIKit

enum ChatModule {
    @MainActor
    static func create() -> ChatViewController {
        let dataManager = makeDataManager()
        let presenter = ChatPresenter()
        let interactor = ChatInteractor(
            dataManager: dataManager,
            presenter: presenter,
            aiService: ChatAIService(),
            configurationStore: ChatAIConfigurationStore()
        )
        let viewController = ChatViewController(interactor: interactor)
        
        presenter.view = viewController
        
        return viewController
    }
    
    private static func makeDataManager() -> DataManager {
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
