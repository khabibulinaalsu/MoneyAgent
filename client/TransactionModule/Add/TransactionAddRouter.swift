import UIKit

@MainActor
protocol TransactionAddRoutingLogic: AnyObject {
    func routeToCodeScanner(
        from viewController: UIViewController?,
        onResult: @escaping (String) -> Void,
        onError: @escaping (String) -> Void
    )
}

@MainActor
final class TransactionAddRouter: NSObject, TransactionAddRoutingLogic {
    private let codeScannerService: CodeScannerServicing
    private var imagePickerDelegate: CodeImagePickerDelegate?
    
    init(codeScannerService: CodeScannerServicing) {
        self.codeScannerService = codeScannerService
    }
    
    func routeToCodeScanner(
        from viewController: UIViewController?,
        onResult: @escaping (String) -> Void,
        onError: @escaping (String) -> Void
    ) {
        let alertController = UIAlertController(
            title: "Добавить код",
            message: nil,
            preferredStyle: .actionSheet
        )
        alertController.addAction(UIAlertAction(title: "Сканировать камерой", style: .default) { [weak self, weak viewController] _ in
            self?.presentCameraScanner(from: viewController, onResult: onResult, onError: onError)
        })
        alertController.addAction(UIAlertAction(title: "Выбрать фото", style: .default) { [weak self, weak viewController] _ in
            self?.presentPhotoPicker(from: viewController, onResult: onResult, onError: onError)
        })
        alertController.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        if let view = viewController?.view, let popoverPresentationController = alertController.popoverPresentationController {
            popoverPresentationController.sourceView = view
            popoverPresentationController.sourceRect = CGRect(
                x: view.bounds.maxX,
                y: view.safeAreaInsets.top,
                width: 1,
                height: 1
            )
            popoverPresentationController.permittedArrowDirections = [.up, .right]
        }
        
        viewController?.present(alertController, animated: true)
    }
    
    private func presentCameraScanner(
        from viewController: UIViewController?,
        onResult: @escaping (String) -> Void,
        onError: @escaping (String) -> Void
    ) {
        let scannerViewController = codeScannerService.makeCameraScannerViewController(
            onResult: { [weak viewController] result in
                viewController?.dismiss(animated: true) {
                    onResult(result.payload)
                }
            },
            onCancel: { [weak viewController] in
                viewController?.dismiss(animated: true)
            },
            onError: { error in
                onError(Self.errorMessage(for: error))
            }
        )
        let navigationController = UINavigationController(rootViewController: scannerViewController)
        navigationController.modalPresentationStyle = .fullScreen
        viewController?.present(navigationController, animated: true)
    }
    
    private func presentPhotoPicker(
        from viewController: UIViewController?,
        onResult: @escaping (String) -> Void,
        onError: @escaping (String) -> Void
    ) {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            onError("Галерея недоступна")
            return
        }
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.sourceType = .photoLibrary
        imagePickerController.mediaTypes = ["public.image"]
        
        let delegate = CodeImagePickerDelegate(
            codeScannerService: codeScannerService,
            onResult: onResult,
            onError: { error in
                onError(Self.errorMessage(for: error))
            },
            onFinish: { [weak self] in
                self?.imagePickerDelegate = nil
            }
        )
        imagePickerDelegate = delegate
        imagePickerController.delegate = delegate
        
        viewController?.present(imagePickerController, animated: true)
    }
    
    private static func errorMessage(for error: CodeScannerError) -> String {
        switch error {
        case .cameraUnavailable:
            return "Камера недоступна"
        case .cameraAccessDenied:
            return "Нет доступа к камере"
        case .invalidImage:
            return "Не удалось открыть изображение"
        case .noCodeFound:
            return "QR-код или штрихкод не найден"
        }
    }
}

private final class CodeImagePickerDelegate: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private let codeScannerService: CodeScannerServicing
    private let onResult: (String) -> Void
    private let onError: (CodeScannerError) -> Void
    private let onFinish: () -> Void
    
    init(
        codeScannerService: CodeScannerServicing,
        onResult: @escaping (String) -> Void,
        onError: @escaping (CodeScannerError) -> Void,
        onFinish: @escaping () -> Void
    ) {
        self.codeScannerService = codeScannerService
        self.onResult = onResult
        self.onError = onError
        self.onFinish = onFinish
    }
    
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        defer {
            onFinish()
        }
        
        guard let image = info[.originalImage] as? UIImage else {
            picker.dismiss(animated: true) { [onError] in
                onError(.invalidImage)
            }
            return
        }
        
        do {
            let result = try codeScannerService.scanImage(image)
            picker.dismiss(animated: true) { [onResult] in
                onResult(result.payload)
            }
        } catch let error as CodeScannerError {
            picker.dismiss(animated: true) { [onError] in
                onError(error)
            }
        } catch {
            picker.dismiss(animated: true) { [onError] in
                onError(.noCodeFound)
            }
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true) { [onFinish] in
            onFinish()
        }
    }
}
