import UIKit

final class AuthViewController: UIViewController {
    private let interactor: AuthBusinessLogic
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .largeTitle)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let onboardingStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        return stackView
    }()
    
    private let createPinButton: UIButton = {
        let button = UIButton(type: .system)
        button.configuration = .filled()
        button.configuration?.title = "Создать пинкод"
        button.configuration?.cornerStyle = .medium
        return button
    }()
    
    private let skipButton: UIButton = {
        let button = UIButton(type: .system)
        button.configuration = .plain()
        button.configuration?.title = "Пропустить"
        return button
    }()
    
    private let pinStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 28
        stackView.isHidden = true
        return stackView
    }()
    
    private let dotsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.distribution = .equalSpacing
        return stackView
    }()
    
    private var dotViews: [UIView] = []
    private let keypadStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 12
        return stackView
    }()
    
    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .callout)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .systemRed
        label.textAlignment = .center
        label.numberOfLines = 0
        label.alpha = 0
        return label
    }()
    
    private var biometryButton: UIButton?
    
    init(interactor: AuthBusinessLogic) {
        self.interactor = interactor
        super.init(nibName: nil, bundle: nil)
        hidesBottomBarWhenPushed = true
    }
    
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
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        let contentStackView = UIStackView(arrangedSubviews: [
            makeLockImageView(),
            titleLabel,
            subtitleLabel,
            messageLabel,
            onboardingStackView,
            pinStackView
        ])
        contentStackView.axis = .vertical
        contentStackView.alignment = .center
        contentStackView.spacing = 18
        
        view.addSubview(contentStackView)
        setupOnboardingStack()
        setupPinStack()
        
        createPinButton.addTarget(self, action: #selector(createPinButtonTapped), for: .touchUpInside)
        skipButton.addTarget(self, action: #selector(skipButtonTapped), for: .touchUpInside)
        
        contentStackView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            contentStackView.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            contentStackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            contentStackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            
            onboardingStackView.widthAnchor.constraint(equalTo: contentStackView.widthAnchor),
            pinStackView.widthAnchor.constraint(equalTo: contentStackView.widthAnchor),
            createPinButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 48)
        ])
    }
    
    private func setupOnboardingStack() {
        onboardingStackView.addArrangedSubview(createPinButton)
        onboardingStackView.addArrangedSubview(skipButton)
    }
    
    private func setupPinStack() {
        let dotsContainer = UIView()
        dotsContainer.addSubview(dotsStackView)
        dotsStackView.translatesAutoresizingMaskIntoConstraints = false
        
        for _ in 0..<4 {
            let dotView = UIView()
            dotView.backgroundColor = .tertiaryLabel
            dotView.layer.cornerRadius = 7
            dotView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                dotView.widthAnchor.constraint(equalToConstant: 14),
                dotView.heightAnchor.constraint(equalToConstant: 14)
            ])
            dotViews.append(dotView)
            dotsStackView.addArrangedSubview(dotView)
        }
        
        pinStackView.addArrangedSubview(dotsContainer)
        pinStackView.addArrangedSubview(keypadStackView)
        
        NSLayoutConstraint.activate([
            dotsStackView.centerXAnchor.constraint(equalTo: dotsContainer.centerXAnchor),
            dotsStackView.topAnchor.constraint(equalTo: dotsContainer.topAnchor),
            dotsStackView.bottomAnchor.constraint(equalTo: dotsContainer.bottomAnchor),
            dotsStackView.widthAnchor.constraint(equalToConstant: 116)
        ])
        
        makeKeypad()
    }
    
    private func makeKeypad() {
        let rows = [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9]
        ]
        
        rows.forEach { numbers in
            keypadStackView.addArrangedSubview(makeKeypadRow(numbers.map { makeNumberButton($0) }))
        }
        
        let biometryButton = makeIconButton(image: .faceid, accessibilityLabel: "Биометрия")
        biometryButton.addTarget(self, action: #selector(biometryButtonTapped), for: .touchUpInside)
        self.biometryButton = biometryButton
        
        let zeroButton = makeNumberButton(0)
        let deleteButton = makeIconButton(image: .deleteSymbol, accessibilityLabel: "Удалить")
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
        
        keypadStackView.addArrangedSubview(makeKeypadRow([biometryButton, zeroButton, deleteButton]))
    }
    
    private func makeKeypadRow(_ buttons: [UIButton]) -> UIStackView {
        let row = UIStackView(arrangedSubviews: buttons)
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 12
        return row
    }
    
    private func makeNumberButton(_ number: Int) -> UIButton {
        let button = UIButton(type: .system)
        button.configuration = .gray()
        button.configuration?.title = String(number)
        button.configuration?.cornerStyle = .capsule
        button.titleLabel?.font = .preferredFont(forTextStyle: .title2)
        button.tag = number
        button.addTarget(self, action: #selector(numberButtonTapped(_:)), for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 56).isActive = true
        return button
    }
    
    private func makeIconButton(image: UIImage?, accessibilityLabel: String) -> UIButton {
        let button = UIButton(type: .system)
        button.configuration = .gray()
        button.configuration?.image = image
        button.configuration?.cornerStyle = .capsule
        button.accessibilityLabel = accessibilityLabel
        button.heightAnchor.constraint(equalToConstant: 56).isActive = true
        return button
    }
    
    private func makeLockImageView() -> UIImageView {
        let imageView = UIImageView(image: .lockShield)
        imageView.tintColor = .systemBlue
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: 56),
            imageView.heightAnchor.constraint(equalToConstant: 56)
        ])
        return imageView
    }
    
    private func updateDots(filledCount: Int) {
        dotViews.enumerated().forEach { index, dotView in
            dotView.backgroundColor = index < filledCount ? .label : .tertiaryLabel
        }
    }
    
    private func showMessage(_ message: String) {
        messageLabel.text = message
        UIView.animate(withDuration: 0.2) {
            self.messageLabel.alpha = 1
        }
    }
    
    private func clearMessage() {
        messageLabel.text = nil
        messageLabel.alpha = 0
    }
    
    @objc private func createPinButtonTapped() {
        clearMessage()
        interactor.createPinTapped()
    }
    
    @objc private func skipButtonTapped() {
        interactor.skipTapped()
    }
    
    @objc private func numberButtonTapped(_ sender: UIButton) {
        clearMessage()
        interactor.numberTapped(sender.tag)
    }
    
    @objc private func deleteButtonTapped() {
        clearMessage()
        interactor.deleteTapped()
    }
    
    @objc private func biometryButtonTapped() {
        clearMessage()
        interactor.authenticateWithBiometryTapped()
    }
    
    private func showBiometryPrompt(_ viewModel: AuthBiometryPromptViewModel) {
        let alertController = UIAlertController(
            title: viewModel.title,
            message: viewModel.message,
            preferredStyle: .alert
        )
        
        alertController.addAction(UIAlertAction(title: viewModel.skipTitle, style: .cancel) { [weak self] _ in
            self?.interactor.skipBiometryAfterPinConfirmationTapped()
        })
        alertController.addAction(UIAlertAction(title: viewModel.enableTitle, style: .default) { [weak self] _ in
            self?.interactor.enableBiometryAfterPinConfirmationTapped()
        })
        
        present(alertController, animated: true)
    }
}

extension AuthViewController: AuthDisplayLogic {
    func display(state: AuthViewState) {
        switch state {
        case .onboarding(let viewModel):
            titleLabel.text = viewModel.title
            subtitleLabel.text = viewModel.subtitle
            onboardingStackView.isHidden = false
            pinStackView.isHidden = true
            updateDots(filledCount: 0)
        case .pin(let viewModel):
            titleLabel.text = viewModel.title
            subtitleLabel.text = viewModel.subtitle
            onboardingStackView.isHidden = true
            pinStackView.isHidden = false
            updateDots(filledCount: viewModel.digitsCount)
            biometryButton?.alpha = viewModel.showsBiometryButton ? 1 : 0
            biometryButton?.isEnabled = viewModel.showsBiometryButton
            biometryButton?.configuration?.image = UIImage(systemName: viewModel.biometryIconName)
            biometryButton?.accessibilityLabel = viewModel.biometryTitle
        case .biometryPrompt(let viewModel):
            updateDots(filledCount: 0)
            showBiometryPrompt(viewModel)
        case .error(let message):
            showMessage(message)
        }
    }
}
