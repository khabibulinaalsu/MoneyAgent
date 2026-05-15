import UIKit

extension UIViewController {
    func enableKeyboardDismissOnTap(cancelsTouchesInView: Bool = false) {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboardFromTap))
        tapGesture.cancelsTouchesInView = cancelsTouchesInView
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissKeyboardFromTap() {
        view.endEditing(true)
    }
}
