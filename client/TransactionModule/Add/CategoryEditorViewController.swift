import UIKit

final class CategoryEditorViewController: UIViewController {
    var onSave: ((CategoryDraft) -> Void)?
    
    private let category: CategoryEditorModel?
    private let iconNames = UIImage.categoryPickerIconNames
    private let colorHEXValues = [
        "#FF3B30",
        "#FF9500",
        "#FFCC00",
        "#34C759",
        "#30B0C7",
        "#007AFF",
        "#5856D6",
        "#AF52DE",
        "#FF2D55",
        "#8E8E93",
        "#A15C38",
        "#64D2FF"
    ]
    
    private var selectedIconName: String
    private var selectedColorHEX: String
    
    private let nameTextField: UITextField = {
        let textField = UITextField()
        textField.placeholder = "Название"
        textField.borderStyle = .roundedRect
        textField.clearButtonMode = .whileEditing
        return textField
    }()
    
    private lazy var iconCollectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 12
        layout.minimumLineSpacing = 12
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.register(CategoryIconPickerCell.self, forCellWithReuseIdentifier: CategoryIconPickerCell.reuseIdentifier)
        collectionView.dataSource = self
        collectionView.delegate = self
        return collectionView
    }()
    
    private lazy var colorCollectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.minimumInteritemSpacing = 12
        layout.minimumLineSpacing = 12
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.register(CategoryColorPickerCell.self, forCellWithReuseIdentifier: CategoryColorPickerCell.reuseIdentifier)
        collectionView.dataSource = self
        collectionView.delegate = self
        return collectionView
    }()
    
    init(category: CategoryEditorModel?) {
        self.category = category
        self.selectedIconName = category?.iconName ?? UIImage.categoryPickerIconNames.first ?? "tag.fill"
        self.selectedColorHEX = category?.colorHEX ?? "#007AFF"
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        enableKeyboardDismissOnTap()
        configure()
    }
    
    private func setupUI() {
        title = category == nil ? "Новая категория" : "Категория"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: .save,
            style: .prominent,
            target: self,
            action: #selector(saveButtonTapped)
        )
        
        nameTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        
        let iconTitleLabel = makeTitleLabel(text: "Иконка")
        let colorTitleLabel = makeTitleLabel(text: "Цвет")
        
        let stackView = UIStackView(arrangedSubviews: [
            nameTextField,
            iconTitleLabel,
            iconCollectionView,
            colorTitleLabel,
            colorCollectionView
        ])
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.setCustomSpacing(24, after: nameTextField)
        
        view.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        iconCollectionView.translatesAutoresizingMaskIntoConstraints = false
        colorCollectionView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            
            iconCollectionView.heightAnchor.constraint(equalToConstant: 276),
            colorCollectionView.heightAnchor.constraint(equalToConstant: 112)
        ])
    }
    
    private func configure() {
        nameTextField.text = category?.name
        updateSaveButton()
    }
    
    private func makeTitleLabel(text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }
    
    @objc private func textFieldDidChange() {
        updateSaveButton()
    }
    
    private func updateSaveButton() {
        navigationItem.rightBarButtonItem?.isEnabled = !(nameTextField.text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty
    }
    
    @objc private func saveButtonTapped() {
        let name = (nameTextField.text ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !name.isEmpty else { return }
        
        onSave?(CategoryDraft(
            name: name,
            iconName: selectedIconName,
            colorHEX: selectedColorHEX
        ))
        navigationController?.popViewController(animated: true)
    }
}

extension CategoryEditorViewController: UICollectionViewDataSource {
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        collectionView === iconCollectionView ? iconNames.count : colorHEXValues.count
    }
    
    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        if collectionView === iconCollectionView {
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: CategoryIconPickerCell.reuseIdentifier,
                for: indexPath
            ) as? CategoryIconPickerCell ?? CategoryIconPickerCell()
            let iconName = iconNames[indexPath.item]
            cell.configure(iconName: iconName, isSelected: iconName == selectedIconName)
            return cell
        }
        
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: CategoryColorPickerCell.reuseIdentifier,
            for: indexPath
        ) as? CategoryColorPickerCell ?? CategoryColorPickerCell()
        let colorHEX = colorHEXValues[indexPath.item]
        cell.configure(colorHEX: colorHEX, isSelected: colorHEX == selectedColorHEX)
        return cell
    }
}

extension CategoryEditorViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView === iconCollectionView {
            selectedIconName = iconNames[indexPath.item]
        } else {
            selectedColorHEX = colorHEXValues[indexPath.item]
        }
        
        collectionView.reloadData()
    }
}

extension CategoryEditorViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        CGSize(width: 44, height: 44)
    }
}

private final class CategoryIconPickerCell: UICollectionViewCell {
    static let reuseIdentifier = "CategoryIconPickerCell"
    
    private let imageView = UIImageView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(iconName: String, isSelected: Bool) {
        imageView.image = UIImage(systemName: iconName)
        contentView.backgroundColor = isSelected ? .systemBlue.withAlphaComponent(0.15) : .secondarySystemBackground
        contentView.layer.borderWidth = isSelected ? 2 : 0
        contentView.layer.borderColor = UIColor.systemBlue.cgColor
    }
    
    private func setupUI() {
        contentView.layer.cornerRadius = 12
        contentView.clipsToBounds = true
        imageView.tintColor = .label
        imageView.contentMode = .scaleAspectFit
        
        contentView.addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 24),
            imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor)
        ])
    }
}

private final class CategoryColorPickerCell: UICollectionViewCell {
    static let reuseIdentifier = "CategoryColorPickerCell"
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(colorHEX: String, isSelected: Bool) {
        contentView.backgroundColor = UIColor(hex: colorHEX) ?? .systemGray
        contentView.layer.borderWidth = isSelected ? 4 : 0
        contentView.layer.borderColor = UIColor.label.cgColor
    }
    
    private func setupUI() {
        contentView.layer.cornerRadius = 22
        contentView.clipsToBounds = true
    }
}
