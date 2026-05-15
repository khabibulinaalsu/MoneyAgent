import UIKit

final class ChatViewController: UIViewController {
    private let interactor: ChatBusinessLogic
    private var sections: [ChatSection] = []
    private var agents: [ChatAIAgent] = []
    private var selectedAgentID: UUID?
    private var animatedMessageIDs = Set<UUID>()
    private var lastAnimatedLayoutUpdateAt: TimeInterval = 0
    private var isAwaitingAIResponse = false
    
    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 96
        tableView.isPrefetchingEnabled = false
        tableView.backgroundColor = .systemBackground
        tableView.keyboardDismissMode = .interactive
        return tableView
    }()
    
    private let emptyStateLabel: UILabel = {
        let label = UILabel()
        label.text = "Сообщений пока нет"
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    private let inputContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemBackground
        return view
    }()
    
    private let messageTextView: UITextView = {
        let textView = UITextView()
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.backgroundColor = .secondarySystemBackground
        textView.textColor = .label
        textView.tintColor = .systemBlue
        textView.layer.cornerRadius = 18
        textView.layer.borderWidth = 1
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        textView.isScrollEnabled = false
        return textView
    }()
    
    private let sendButton: UIButton = {
        let button = UIButton(type: .system)
        var configuration = UIButton.Configuration.filled()
        configuration.image = .send
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
        button.configuration = configuration
        button.accessibilityLabel = "Отправить"
        button.isEnabled = false
        return button
    }()
    
    init(interactor: ChatBusinessLogic) {
        self.interactor = interactor
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        updateInputAppearance()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (viewController: Self, _) in
            viewController.updateInputAppearance()
        }
        enableKeyboardDismissOnTap()
        interactor.viewDidLoad()
    }
    
    private func setupUI() {
        title = "ИИ агент"
        view.backgroundColor = .systemBackground
        let modelButton = UIBarButtonItem(
            title: selectedAgentTitle(),
            menu: makeAgentsMenu()
        )
        navigationItem.leftBarButtonItem = modelButton
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addAgentButtonTapped)
        )
        
        view.addSubview(tableView)
        view.addSubview(emptyStateLabel)
        view.addSubview(inputContainerView)
        inputContainerView.addSubview(messageTextView)
        inputContainerView.addSubview(sendButton)
        
        tableView.dataSource = self
        tableView.delegate = self
        messageTextView.delegate = self
        sendButton.addTarget(self, action: #selector(sendButtonTapped), for: .touchUpInside)
        
        tableView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateLabel.translatesAutoresizingMaskIntoConstraints = false
        inputContainerView.translatesAutoresizingMaskIntoConstraints = false
        messageTextView.translatesAutoresizingMaskIntoConstraints = false
        sendButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            inputContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputContainerView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            
            messageTextView.topAnchor.constraint(equalTo: inputContainerView.topAnchor, constant: 8),
            messageTextView.leadingAnchor.constraint(equalTo: inputContainerView.leadingAnchor, constant: 12),
            messageTextView.bottomAnchor.constraint(equalTo: inputContainerView.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            messageTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: 38),
            
            sendButton.leadingAnchor.constraint(equalTo: messageTextView.trailingAnchor, constant: 8),
            sendButton.trailingAnchor.constraint(equalTo: inputContainerView.trailingAnchor, constant: -12),
            sendButton.bottomAnchor.constraint(equalTo: messageTextView.bottomAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 38),
            sendButton.heightAnchor.constraint(equalToConstant: 38),
            
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputContainerView.topAnchor),
            
            emptyStateLabel.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyStateLabel.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyStateLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            emptyStateLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
    }
    
    private func configure(sections: [ChatSection]) {
        self.sections = sections
        isAwaitingAIResponse = sections
            .flatMap(\.messages)
            .contains(where: \.isLoading)
        updateInputAvailability()
        tableView.reloadData()
        emptyStateLabel.isHidden = !sections.isEmpty
        scrollToBottom(animated: false)
    }
    
    private func scrollToBottom(animated: Bool) {
        guard
            let lastSection = sections.indices.last,
            let lastRow = sections[lastSection].messages.indices.last
        else {
            return
        }
        
        tableView.scrollToRow(
            at: IndexPath(row: lastRow, section: lastSection),
            at: .bottom,
            animated: animated
        )
    }
    
    private func updateSendButton() {
        updateInputAvailability()
    }
    
    private func updateInputAppearance() {
        let borderColor = UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.24)
                : UIColor.separator
        }
        
        messageTextView.layer.borderColor = borderColor.resolvedColor(with: traitCollection).cgColor
    }

    private func updateInputAvailability() {
        let hasText = !messageTextView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        messageTextView.isEditable = !isAwaitingAIResponse
        messageTextView.isSelectable = !isAwaitingAIResponse
        messageTextView.alpha = isAwaitingAIResponse ? 0.6 : 1.0
        sendButton.isEnabled = hasText && !isAwaitingAIResponse
    }

    private func refreshAnimatedCellLayoutIfNeeded(_ cell: ChatMessageCell) {
        guard
            let indexPath = tableView.indexPath(for: cell),
            let lastSection = sections.indices.last,
            let lastRow = sections[lastSection].messages.indices.last,
            indexPath.section == lastSection,
            indexPath.row == lastRow,
            tableView.indexPathsForVisibleRows?.contains(indexPath) == true,
            !tableView.isDragging,
            !tableView.isDecelerating
        else {
            return
        }

        let now = CACurrentMediaTime()
        guard now - lastAnimatedLayoutUpdateAt >= 0.12 else {
            return
        }
        lastAnimatedLayoutUpdateAt = now

        UIView.performWithoutAnimation {
            tableView.beginUpdates()
            tableView.endUpdates()
        }
        scrollToBottom(animated: false)
    }

    @objc private func sendButtonTapped() {
        let text = messageTextView.text ?? ""
        messageTextView.text = ""
        updateSendButton()
        interactor.sendMessage(text: text)
    }

    @objc private func addAgentButtonTapped() {
        presentAgentForm(title: "Добавить модель", isRequired: false)
    }

    private func presentAgentForm(title: String, isRequired: Bool) {
        let alertController = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        alertController.addTextField { textField in
            textField.placeholder = "Модель нейросети"
            textField.text = self.agents.isEmpty ? "MoneyAgent AI" : nil
        }
        alertController.addTextField { textField in
            textField.placeholder = "Ссылка на сервер"
            textField.keyboardType = .URL
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
        }

        alertController.addAction(UIAlertAction(title: "Сохранить", style: .default) { [weak self, weak alertController] _ in
            guard let self else { return }
            let name = alertController?.textFields?.first?.text ?? ""
            let serverURLString = alertController?.textFields?.dropFirst().first?.text ?? ""
            let isMissingRequiredValue = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || serverURLString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if isRequired && isMissingRequiredValue {
                self.interactor.skipInitialAgentSetup()
                return
            }

            self.interactor.addAgent(name: name, serverURLString: serverURLString)
        })

        let skipTitle = isRequired ? "Пропустить" : "Отмена"
        alertController.addAction(UIAlertAction(title: skipTitle, style: .cancel) { [weak self] _ in
            if isRequired {
                self?.interactor.skipInitialAgentSetup()
            }
        })

        present(alertController, animated: true)
    }

    private func makeAgentsMenu() -> UIMenu {
        guard !agents.isEmpty else {
            return UIMenu(children: [
                UIAction(title: "Добавить нейронку", image: UIImage(systemName: "plus.circle")) { [weak self] _ in
                    self?.presentAgentForm(title: "Добавить нейронку", isRequired: false)
                }
            ])
        }

        let actions = agents.map { agent in
            UIAction(
                title: agent.name,
                state: agent.id == selectedAgentID ? .on : .off
            ) { [weak self] _ in
                self?.interactor.selectAgent(id: agent.id)
            }
        }

        return UIMenu(children: actions)
    }

    private func selectedAgentTitle() -> String {
        guard
            let selectedAgentID,
            let selectedAgent = agents.first(where: { $0.id == selectedAgentID })
        else {
            return "Нейронка"
        }
        return selectedAgent.name
    }

    private func updateAgentsMenu() {
        navigationItem.leftBarButtonItem?.title = selectedAgentTitle()
        navigationItem.leftBarButtonItem?.menu = makeAgentsMenu()
    }
}

extension ChatViewController: ChatDisplayLogic {
    func display(state: ChatViewState) {
        switch state {
        case .loading:
            isAwaitingAIResponse = false
            updateInputAvailability()
            emptyStateLabel.text = "Загрузка..."
            emptyStateLabel.isHidden = false
        case .content(let sections):
            configure(sections: sections)
        case .empty:
            isAwaitingAIResponse = false
            updateInputAvailability()
            configure(sections: [])
            emptyStateLabel.text = "Сообщений пока нет"
            emptyStateLabel.isHidden = false
        case .error(let message):
            isAwaitingAIResponse = false
            updateInputAvailability()
            sections = []
            tableView.reloadData()
            emptyStateLabel.text = message
            emptyStateLabel.isHidden = false
        }
    }

    func displayInitialAgentSetup() {
        presentAgentForm(title: "Сервер нейронки", isRequired: true)
    }

    func displayAgents(_ agents: [ChatAIAgent], selectedID: UUID?) {
        self.agents = agents
        self.selectedAgentID = selectedID
        updateAgentsMenu()
    }

    func displayAlert(kind: ChatAlertKind) {
        let message: String
        switch kind {
        case .server:
            message = "Что-то не так с сервером"
        case .neuralNetwork:
            message = "Что-то не так с нейронкой"
        }

        let alertController = UIAlertController(title: "Ошибка", message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alertController, animated: true)
    }

    func displayChatExitToStart() {
        tabBarController?.selectedIndex = 0
        navigationController?.popToRootViewController(animated: true)
    }
}

extension ChatViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].messages.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: ChatMessageCell = tableView.dequeueReusableCell(at: indexPath)
        let model = sections[indexPath.section].messages[indexPath.row]
        cell.configure(with: model, animated: false)
        return cell
    }
}

extension ChatViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard let chatCell = cell as? ChatMessageCell else { return }
        let model = sections[indexPath.section].messages[indexPath.row]
        let shouldAnimate = model.shouldAnimateResponse && !animatedMessageIDs.contains(model.id)
        if shouldAnimate {
            animatedMessageIDs.insert(model.id)
        }
        chatCell.animatedTextDidChange = { [weak self, weak chatCell] in
            guard let self, let chatCell else { return }
            self.refreshAnimatedCellLayoutIfNeeded(chatCell)
        }
        chatCell.configure(with: model, animated: shouldAnimate)
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let containerView = UIView()
        containerView.backgroundColor = .clear
        
        let glassView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        glassView.layer.cornerRadius = 12
        glassView.layer.cornerCurve = .continuous
        glassView.layer.borderWidth = 1
        glassView.layer.borderColor = UIColor.white.withAlphaComponent(0.28).cgColor
        glassView.clipsToBounds = true
        
        let label = UILabel()
        label.text = sections[section].title
        label.font = .preferredFont(forTextStyle: .caption1)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        
        containerView.addSubview(glassView)
        glassView.contentView.addSubview(label)
        
        glassView.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            glassView.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 6),
            glassView.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            glassView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -6),
            glassView.heightAnchor.constraint(greaterThanOrEqualToConstant: 24),
            glassView.widthAnchor.constraint(greaterThanOrEqualToConstant: 84),
            
            label.topAnchor.constraint(equalTo: glassView.contentView.topAnchor, constant: 4),
            label.leadingAnchor.constraint(equalTo: glassView.contentView.leadingAnchor, constant: 14),
            label.trailingAnchor.constraint(equalTo: glassView.contentView.trailingAnchor, constant: -14),
            label.bottomAnchor.constraint(equalTo: glassView.contentView.bottomAnchor, constant: -4)
        ])
        
        return containerView
    }
}

extension ChatViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        updateSendButton()
    }
}
