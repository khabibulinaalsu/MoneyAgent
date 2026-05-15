import UIKit

enum MainModule {
    @MainActor
    static func create() -> UIViewController {
        let dashboardNC = UINavigationController(rootViewController: DashboardModule.create())
        let transactionsNC = UINavigationController(rootViewController: TransactionModule.create())
        let chatNC = UINavigationController(rootViewController: ChatModule.create())
        let capitalNC = UINavigationController(rootViewController: CapitalModule.create())
        let profileNC = UINavigationController(rootViewController: ProfileModule.create())
        
        dashboardNC.tabBarItem.title = "Дашборды"
        transactionsNC.tabBarItem.title = "Транзакции"
        chatNC.tabBarItem.title = "ИИ агент"
        capitalNC.tabBarItem.title = "Капитал"
        profileNC.tabBarItem.title = "Профиль"
        
        dashboardNC.tabBarItem.image = .dashboard
        transactionsNC.tabBarItem.image = .transactions
        chatNC.tabBarItem.image = .chat
        capitalNC.tabBarItem.image = .capital
        profileNC.tabBarItem.image = .profile
        
        let tabViewController = UITabBarController()
        
        tabViewController.setViewControllers(
            [
                dashboardNC,
                transactionsNC,
                chatNC,
                capitalNC,
                profileNC
            ],
            animated: false
        )
        
        
        let tabbarNC = UINavigationController(rootViewController: tabViewController)
        tabbarNC.setNavigationBarHidden(true, animated: false)
        showAuthIfNeeded(on: tabbarNC, animated: false)
            
        return tabbarNC
    }
    
    @MainActor
    static func showAuthIfNeeded(on navigationController: UINavigationController, animated: Bool) {
        guard AuthModule.shouldShowAuthentication,
              !(navigationController.topViewController is AuthViewController) else {
            return
        }
        
        navigationController.pushViewController(AuthModule.create(), animated: animated)
    }
}
