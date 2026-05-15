import AVFoundation
import ImageIO
import UIKit
import Vision

struct CodeScanResult {
    let payload: String
    let symbology: String
}

enum CodeScannerError: Error {
    case cameraUnavailable
    case cameraAccessDenied
    case invalidImage
    case noCodeFound
}

protocol CodeScannerServicing: AnyObject {
    func makeCameraScannerViewController(
        onResult: @escaping (CodeScanResult) -> Void,
        onCancel: @escaping () -> Void,
        onError: @escaping (CodeScannerError) -> Void
    ) -> UIViewController
    
    func scanImage(_ image: UIImage) throws -> CodeScanResult
}

final class CodeScannerService: CodeScannerServicing {
    func makeCameraScannerViewController(
        onResult: @escaping (CodeScanResult) -> Void,
        onCancel: @escaping () -> Void,
        onError: @escaping (CodeScannerError) -> Void
    ) -> UIViewController {
        CameraCodeScannerViewController(
            onResult: onResult,
            onCancel: onCancel,
            onError: onError
        )
    }
    
    func scanImage(_ image: UIImage) throws -> CodeScanResult {
        guard let cgImage = image.cgImage else {
            throw CodeScannerError.invalidImage
        }
        
        let request = VNDetectBarcodesRequest()
        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: CGImagePropertyOrientation(image.imageOrientation),
            options: [:]
        )
        
        try handler.perform([request])
        
        guard
            let observation = request.results?.first,
            let payload = observation.payloadStringValue
        else {
            throw CodeScannerError.noCodeFound
        }
        
        return CodeScanResult(
            payload: payload,
            symbology: observation.symbology.rawValue
        )
    }
}

private final class CameraCodeScannerViewController: UIViewController {
    private let onResult: (CodeScanResult) -> Void
    private let onCancel: () -> Void
    private let onError: (CodeScannerError) -> Void
    
    private let captureSession = AVCaptureSession()
    private let captureSessionQueue = DispatchQueue(label: "ru.Khabibulina.MoneyAgent.code-scanner.session")
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didFinishScanning = false
    
    init(
        onResult: @escaping (CodeScanResult) -> Void,
        onCancel: @escaping () -> Void,
        onError: @escaping (CodeScannerError) -> Void
    ) {
        self.onResult = onResult
        self.onCancel = onCancel
        self.onError = onError
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        configureCameraAccess()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopCaptureSession()
    }
    
    private func setupUI() {
        title = "Сканер"
        view.backgroundColor = .black
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelButtonTapped)
        )
        
        let guideView = UIView()
        guideView.layer.borderColor = UIColor.systemYellow.cgColor
        guideView.layer.borderWidth = 3
        guideView.layer.cornerRadius = 16
        guideView.backgroundColor = .clear
        
        view.addSubview(guideView)
        guideView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            guideView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            guideView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            guideView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.7),
            guideView.heightAnchor.constraint(equalTo: guideView.widthAnchor)
        ])
    }
    
    private func configureCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureCaptureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] isGranted in
                DispatchQueue.main.async {
                    isGranted ? self?.configureCaptureSession() : self?.finish(with: .cameraAccessDenied)
                }
            }
        case .denied, .restricted:
            finish(with: .cameraAccessDenied)
        @unknown default:
            finish(with: .cameraAccessDenied)
        }
    }
    
    private func configureCaptureSession() {
        guard
            let videoCaptureDevice = AVCaptureDevice.default(for: .video),
            let videoInput = try? AVCaptureDeviceInput(device: videoCaptureDevice),
            captureSession.canAddInput(videoInput)
        else {
            finish(with: .cameraUnavailable)
            return
        }
        
        captureSession.addInput(videoInput)
        
        let metadataOutput = AVCaptureMetadataOutput()
        guard captureSession.canAddOutput(metadataOutput) else {
            finish(with: .cameraUnavailable)
            return
        }
        
        captureSession.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
        metadataOutput.metadataObjectTypes = supportedMetadataTypes(from: metadataOutput)
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.insertSublayer(previewLayer, at: 0)
        self.previewLayer = previewLayer
        
        startCaptureSession()
    }
    
    private func startCaptureSession() {
        captureSessionQueue.async { [captureSession] in
            guard !captureSession.isRunning else {
                return
            }
            
            captureSession.startRunning()
        }
    }
    
    private func stopCaptureSession() {
        captureSessionQueue.async { [captureSession] in
            guard captureSession.isRunning else {
                return
            }
            
            captureSession.stopRunning()
        }
    }
    
    private func supportedMetadataTypes(from output: AVCaptureMetadataOutput) -> [AVMetadataObject.ObjectType] {
        let preferredTypes: [AVMetadataObject.ObjectType] = [
            .qr,
            .ean8,
            .ean13,
            .pdf417,
            .aztec,
            .code128,
            .code39,
            .code93,
            .upce,
            .dataMatrix,
            .interleaved2of5,
            .itf14
        ]
        
        return preferredTypes.filter(output.availableMetadataObjectTypes.contains)
    }
    
    private func finish(with error: CodeScannerError) {
        onError(error)
        onCancel()
    }
    
    @objc private func cancelButtonTapped() {
        onCancel()
    }
}

extension CameraCodeScannerViewController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard
            !didFinishScanning,
            let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
            let payload = metadataObject.stringValue
        else {
            return
        }
        
        didFinishScanning = true
        stopCaptureSession()
        onResult(CodeScanResult(
            payload: payload,
            symbology: metadataObject.type.rawValue
        ))
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up:
            self = .up
        case .down:
            self = .down
        case .left:
            self = .left
        case .right:
            self = .right
        case .upMirrored:
            self = .upMirrored
        case .downMirrored:
            self = .downMirrored
        case .leftMirrored:
            self = .leftMirrored
        case .rightMirrored:
            self = .rightMirrored
        @unknown default:
            self = .up
        }
    }
}
