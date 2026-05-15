import UIKit

@MainActor
protocol AuthRoutingLogic: AnyObject {
    func routeToMain(from viewController: UIViewController?)
}

@MainActor
final class AuthRouter: AuthRoutingLogic {
    func routeToMain(from viewController: UIViewController?) {
        if let navigationController = viewController?.navigationController,
           navigationController.viewControllers.count > 1 {
            navigationController.popViewController(animated: true)
        } else {
            viewController?.dismiss(animated: true)
        }
    }
}
