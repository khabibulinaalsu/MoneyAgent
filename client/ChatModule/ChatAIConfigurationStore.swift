import Foundation

struct ChatAIAgent: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    var serverURLString: String
}

final class ChatAIConfigurationStore {
    private enum Keys {
        static let agents = "chat.ai.agents"
        static let selectedAgentID = "chat.ai.selectedAgentID"
    }

    private let userDefaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var agents: [ChatAIAgent] {
        guard let data = userDefaults.data(forKey: Keys.agents),
              let agents = try? decoder.decode([ChatAIAgent].self, from: data) else {
            return []
        }

        return agents
    }

    var selectedAgent: ChatAIAgent? {
        let savedIDString = userDefaults.string(forKey: Keys.selectedAgentID)
        let savedID = savedIDString.flatMap(UUID.init(uuidString:))
        let storedAgents = agents

        if let savedID, let agent = storedAgents.first(where: { $0.id == savedID }) {
            return agent
        }

        return storedAgents.first
    }

    func addAgent(name: String, serverURLString: String) -> ChatAIAgent {
        let agent = ChatAIAgent(
            id: UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            serverURLString: normalizedServerURLString(serverURLString)
        )

        var storedAgents = agents
        storedAgents.append(agent)
        save(agents: storedAgents)
        selectAgent(id: agent.id)
        return agent
    }

    func selectAgent(id: UUID) {
        userDefaults.set(id.uuidString, forKey: Keys.selectedAgentID)
    }

    private func save(agents: [ChatAIAgent]) {
        guard let data = try? encoder.encode(agents) else {
            return
        }

        userDefaults.set(data, forKey: Keys.agents)
    }

    private func normalizedServerURLString(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, URL(string: trimmed)?.scheme == nil else {
            return trimmed
        }

        return "http://\(trimmed)"
    }
}
