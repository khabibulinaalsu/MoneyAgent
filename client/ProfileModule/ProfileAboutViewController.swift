import UIKit

final class ProfileAboutViewController: UIViewController {
    private let viewModel: ProfileAboutViewModel
    private let onDemoModeChanged: (Bool) async throws -> Void

    private var sections: [ProfileAboutSectionViewModel]
    private var isApplyingDemoMode = false

    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.rowHeight = UITableView.automaticDimension
        return tableView
    }()

    init(
        viewModel: ProfileAboutViewModel,
        onDemoModeChanged: @escaping (Bool) async throws -> Void
    ) {
        self.viewModel = viewModel
        self.sections = viewModel.sections
        self.onDemoModeChanged = onDemoModeChanged
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    private func setupUI() {
        title = viewModel.title
        view.backgroundColor = .systemBackground

        tableView.dataSource = self
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func handleDemoModeToggle(_ isOn: Bool, toggle: UISwitch) {
        guard !isApplyingDemoMode else {
            return
        }

        let previousValue = !isOn
        isApplyingDemoMode = true
        toggle.isEnabled = false

        Task { [weak self] in
            guard let self else {
                return
            }

            do {
                try await onDemoModeChanged(isOn)
                await MainActor.run {
                    self.updateDemoModeRow(isOn: isOn)
                    self.isApplyingDemoMode = false
                    self.tableView.reloadData()
                }
            } catch {
                await MainActor.run {
                    toggle.setOn(previousValue, animated: true)
                    self.updateDemoModeRow(isOn: previousValue)
                    self.isApplyingDemoMode = false
                    self.tableView.reloadData()
                    self.presentErrorAlert(message: "Не удалось применить демо-режим")
                }
            }
        }
    }

    private func updateDemoModeRow(isOn: Bool) {
        for sectionIndex in sections.indices {
            for rowIndex in sections[sectionIndex].rows.indices {
                if sections[sectionIndex].rows[rowIndex].id == .demoMode {
                    sections[sectionIndex].rows[rowIndex] = ProfileAboutRowViewModel(
                        id: .demoMode,
                        title: sections[sectionIndex].rows[rowIndex].title,
                        accessory: .toggle(isOn: isOn, isEnabled: true)
                    )
                    return
                }
            }
        }
    }

    private func presentErrorAlert(message: String) {
        let alert = UIAlertController(title: "Ошибка", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension ProfileAboutViewController: UITableViewDataSource {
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
        let row = sections[indexPath.section].rows[indexPath.row]
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)

        switch row.accessory {
        case .value(let value):
            var content = UIListContentConfiguration.valueCell()
            content.text = row.title
            content.secondaryText = value
            cell.contentConfiguration = content
            cell.selectionStyle = .none
            cell.accessoryView = nil

        case .toggle(let isOn, let isEnabled):
            var content = UIListContentConfiguration.cell()
            content.text = row.title
            cell.contentConfiguration = content
            cell.selectionStyle = .none

            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.isEnabled = isEnabled && !isApplyingDemoMode
            toggle.addAction(UIAction { [weak self] action in
                guard let self,
                      let switchControl = action.sender as? UISwitch else {
                    return
                }

                self.handleDemoModeToggle(switchControl.isOn, toggle: switchControl)
            }, for: .valueChanged)
            cell.accessoryView = toggle
        }

        return cell
    }
}
