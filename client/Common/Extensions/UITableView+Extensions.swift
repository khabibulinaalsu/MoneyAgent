import UIKit

extension UITableView {
    func dequeueReusableCell<T: UITableViewCell>(at indexPath: IndexPath) -> T {
        let identifier = String(describing: T.self)
        register(T.self, forCellReuseIdentifier: identifier)
        return dequeueReusableCell(withIdentifier: identifier, for: indexPath) as? T ?? T()
    }
}
