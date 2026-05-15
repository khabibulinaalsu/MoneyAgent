import UIKit

final class ProfileViewController: UIViewController {
    private let interactor: ProfileBusinessLogic
    private var sections: [ProfileSectionViewModel] = []
    private var pinPromptValues: [ObjectIdentifier: String] = [:]
    private var profileEditButtonItem: UIBarButtonItem?
    
    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 56
        return tableView
    }()
    
    private let headerView = ProfileHeaderView(frame: .zero)
    
    init(interactor: ProfileBusinessLogic) {
        self.interactor = interactor
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        interactor.viewDidLoad()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeaderSize()
    }
    
    private func setupUI() {
        title = "Профиль"
        view.backgroundColor = .systemBackground
        let editButtonItem = UIBarButtonItem(
            image: .edit,
            style: .plain,
            target: self,
            action: #selector(editProfileButtonTapped)
        )
        profileEditButtonItem = editButtonItem
        navigationItem.rightBarButtonItem = editButtonItem
        
        tableView.dataSource = self
        tableView.delegate = self
        let initialHeaderWidth = view.bounds.width > 0 ? view.bounds.width : UIScreen.main.bounds.width
        headerView.frame = CGRect(x: 0, y: 0, width: initialHeaderWidth, height: 1)
        tableView.tableHeaderView = headerView
        
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func updateHeader(with viewModel: ProfileViewModel) {
        headerView.configure(
            avatarData: viewModel.avatarData,
            displayName: viewModel.displayName
        )
        updateHeaderSize()
    }
    
    private func updateHeaderSize() {
        guard let headerView = tableView.tableHeaderView else {
            return
        }
        let width = tableView.bounds.width
        guard width > 0 else {
            return
        }
        
        let targetSize = CGSize(
            width: width,
            height: UIView.layoutFittingCompressedSize.height
        )
        let height = headerView.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        
        guard headerView.frame.width != width || headerView.frame.height != height else {
            return
        }
        
        headerView.frame = CGRect(
            x: 0,
            y: 0,
            width: width,
            height: height
        )
        tableView.tableHeaderView = headerView
    }
    
    private func makeCell(for row: ProfileRowViewModel) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        var content = UIListContentConfiguration.subtitleCell()
        content.text = row.title
        content.secondaryText = row.subtitle
        content.image = UIImage(systemName: row.iconName)
        content.imageProperties.tintColor = .systemBlue
        cell.contentConfiguration = content
        cell.selectionStyle = .default
        cell.accessoryView = nil
        cell.accessoryType = .none
        
        switch row.accessory {
        case .disclosure:
            cell.accessoryType = .disclosureIndicator
        case .value(let value):
            cell.accessoryView = makeValueAccessory(title: value)
        case .toggle(let isOn, let isEnabled):
            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.isEnabled = isEnabled
            toggle.addAction(UIAction { [weak self] action in
                guard let toggle = action.sender as? UISwitch else {
                    return
                }
                
                self?.handleToggle(rowID: row.id, isOn: toggle.isOn)
            }, for: .valueChanged)
            cell.selectionStyle = .none
            cell.accessoryView = toggle
        }
        
        return cell
    }
    
    private func makeValueAccessory(title: String) -> UILabel {
        let label = UILabel()
        label.text = title
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
    }
    
    private func showEditOptions(_ viewModel: ProfileEditOptionsViewModel) {
        let alertController = UIAlertController(
            title: viewModel.title,
            message: nil,
            preferredStyle: .actionSheet
        )
        
        alertController.addAction(UIAlertAction(title: viewModel.editNameTitle, style: .default) { [weak self] _ in
            self?.interactor.editNameTapped()
        })
        alertController.addAction(UIAlertAction(title: viewModel.chooseAvatarTitle, style: .default) { [weak self] _ in
            self?.showAvatarPicker()
        })
        
        if let removeAvatarTitle = viewModel.removeAvatarTitle {
            alertController.addAction(UIAlertAction(title: removeAvatarTitle, style: .destructive) { [weak self] _ in
                self?.interactor.deleteAvatar()
            })
        }
        
        alertController.addAction(UIAlertAction(title: viewModel.cancelTitle, style: .cancel))
        
        if let popoverPresentationController = alertController.popoverPresentationController {
            popoverPresentationController.barButtonItem = profileEditButtonItem
        }
        
        present(alertController, animated: true)
    }
    
    private func showAvatarPicker() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            showAlert(title: "Ошибка", message: "Галерея недоступна")
            return
        }
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.sourceType = .photoLibrary
        imagePickerController.mediaTypes = ["public.image"]
        imagePickerController.allowsEditing = true
        imagePickerController.delegate = self
        
        present(imagePickerController, animated: true)
    }
    
    private func makeAvatarData(from image: UIImage) -> Data? {
        return image.heicData()
    }
    
    private func handleToggle(rowID: ProfileRowID, isOn: Bool) {
        switch rowID {
        case .biometry:
            interactor.biometrySwitchChanged(isOn: isOn)
        case .iCloudSync:
            interactor.iCloudSyncSwitchChanged(isOn: isOn)
        default:
            break
        }
    }
    
    private func showNamePrompt(_ viewModel: ProfileNamePromptViewModel) {
        let alertController = UIAlertController(
            title: viewModel.title,
            message: viewModel.message,
            preferredStyle: .alert
        )
        alertController.addTextField { textField in
            textField.placeholder = viewModel.placeholder
            textField.autocapitalizationType = .words
            textField.returnKeyType = .done
        }
        
        alertController.addAction(UIAlertAction(title: viewModel.laterTitle, style: .cancel))
        alertController.addAction(UIAlertAction(title: viewModel.saveTitle, style: .default) { [weak self, weak alertController] _ in
            self?.interactor.editName(name: alertController?.textFields?.first?.text)
        })
        
        present(alertController, animated: true)
    }
    
    private func showPinPrompt(_ viewModel: ProfilePinPromptViewModel) {
        let alertController = UIAlertController(
            title: viewModel.title,
            message: viewModel.message,
            preferredStyle: .alert
        )
        if let oldPlaceholder = viewModel.oldPlaceholder {
            alertController.addTextField { textField in
                self.configurePinTextField(textField, placeholder: oldPlaceholder)
            }
        }
        alertController.addTextField { textField in
            self.configurePinTextField(textField, placeholder: viewModel.firstPlaceholder)
        }
        alertController.addTextField { textField in
            self.configurePinTextField(textField, placeholder: viewModel.secondPlaceholder)
        }
        
        alertController.addAction(UIAlertAction(title: viewModel.cancelTitle, style: .cancel) { [weak self] _ in
            self?.pinPromptValues.removeAll()
        })
        alertController.addAction(UIAlertAction(title: viewModel.saveTitle, style: .default) { [weak self, weak alertController] _ in
            let pinTextFields = alertController?.textFields ?? []
            let hasOldPinField = viewModel.oldPlaceholder != nil
            let oldTextField = hasOldPinField ? pinTextFields.first : nil
            let firstTextFieldIndex = hasOldPinField ? 1 : 0
            let firstTextField = pinTextFields.indices.contains(firstTextFieldIndex)
                ? pinTextFields[firstTextFieldIndex]
                : nil
            let repeatedTextFieldIndex = firstTextFieldIndex + 1
            let repeatedTextField = pinTextFields.indices.contains(repeatedTextFieldIndex)
                ? pinTextFields[repeatedTextFieldIndex]
                : nil
            
            self?.interactor.changePin(
                oldPin: oldTextField.flatMap { self?.pinValue(for: $0) },
                firstPin: firstTextField.flatMap { self?.pinValue(for: $0) },
                repeatedPin: repeatedTextField.flatMap { self?.pinValue(for: $0) }
            )
            self?.pinPromptValues.removeAll()
        })
        
        present(alertController, animated: true)
    }
    
    private func showPinDeletePrompt(_ viewModel: ProfilePinDeletePromptViewModel) {
        let alertController = UIAlertController(
            title: viewModel.title,
            message: viewModel.message,
            preferredStyle: .alert
        )
        alertController.addTextField { textField in
            self.configurePinTextField(textField, placeholder: viewModel.oldPlaceholder)
        }
        alertController.addAction(UIAlertAction(title: viewModel.cancelTitle, style: .cancel) { [weak self] _ in
            self?.pinPromptValues.removeAll()
        })
        alertController.addAction(UIAlertAction(title: viewModel.deleteTitle, style: .destructive) { [weak self, weak alertController] _ in
            let oldPinTextField = alertController?.textFields?.first
            self?.interactor.deletePin(oldPin: oldPinTextField.flatMap { self?.pinValue(for: $0) })
            self?.pinPromptValues.removeAll()
        })
        
        present(alertController, animated: true)
    }
    
    private func configurePinTextField(_ textField: UITextField, placeholder: String) {
        pinPromptValues[ObjectIdentifier(textField)] = ""
        textField.placeholder = placeholder
        textField.keyboardType = .numberPad
        textField.textAlignment = .center
        textField.font = .monospacedDigitSystemFont(ofSize: 18, weight: .medium)
        textField.adjustsFontForContentSizeCategory = true
        textField.textColor = .label
        textField.tintColor = .clear
        textField.delegate = self
    }
    
    private func pinValue(for textField: UITextField) -> String? {
        pinPromptValues[ObjectIdentifier(textField)]
    }
    
    private func showAlert(title: String, message: String) {
        let alertController = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: "OK", style: .default))
        present(alertController, animated: true)
    }
    
    @objc private func editProfileButtonTapped() {
        interactor.editProfileTapped()
    }
}

extension ProfileViewController: ProfileDisplayLogic {
    func display(state: ProfileViewState) {
        switch state {
        case .content(let viewModel):
            sections = viewModel.sections
            updateHeader(with: viewModel)
            tableView.reloadData()
        case .editOptions(let viewModel):
            showEditOptions(viewModel)
        case .namePrompt(let viewModel):
            showNamePrompt(viewModel)
        case .pinPrompt(let viewModel):
            showPinPrompt(viewModel)
        case .pinDeletePrompt(let viewModel):
            showPinDeletePrompt(viewModel)
        case .message(let message):
            showAlert(title: "Профиль", message: message)
        case .error(let message):
            showAlert(title: "Ошибка", message: message)
        }
    }
}

extension ProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        let selectedImage = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
        
        guard let selectedImage,
              let avatarData = makeAvatarData(from: selectedImage) else {
            picker.dismiss(animated: true) { [weak self] in
                self?.showAlert(title: "Ошибка", message: "Не удалось открыть изображение")
            }
            return
        }
        
        picker.dismiss(animated: true) { [weak self] in
            self?.interactor.updateAvatar(data: avatarData)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

extension ProfileViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        makeCell(for: sections[indexPath.section].rows[indexPath.row])
    }
}

extension ProfileViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section].rows[indexPath.row]
        
        guard case .toggle = row.accessory else {
            interactor.rowSelected(row.id)
            return
        }
    }
}

extension ProfileViewController: UITextFieldDelegate {
    func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        let key = ObjectIdentifier(textField)
        guard let currentValue = pinPromptValues[key] else {
            return true
        }
        
        let digits = string.filter(\.isNumber)
        let updatedValue = (currentValue as NSString)
            .replacingCharacters(in: range, with: String(digits))
            .prefix(4)
        let pin = String(updatedValue)
        
        pinPromptValues[key] = pin
        textField.text = String(repeating: "*", count: pin.count)
        return false
    }
}
