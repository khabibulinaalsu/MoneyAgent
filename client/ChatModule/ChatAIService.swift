import Foundation

enum ChatAIServiceError: Error {
    case invalidServerURL
    case server
    case neuralNetwork
}

struct ChatAIRequirements: Decodable {
    let requirements: [String]
    let period: String
}

struct ChatAIDataPayload: Encodable {
    let transactions: [ChatAITransactionPayload]?
    let assets: [ChatAIAssetPayload]?
}

struct ChatAITransactionPayload: Encodable {
    let id: String
    let date: String
    let amount: Decimal
    let currency: String
    let category: String
    let merchant: String?
    let comment: String?
}

struct ChatAIAssetPayload: Encodable {
    let id: String
    let name: String
    let type: String
    let balance: Decimal?
    let currency: String
    let details: [String: String]?
}

final class ChatAIService {
    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(session: URLSession = .shared) {
        self.session = session
    }

    func requirements(for message: String, agent: ChatAIAgent) async throws -> ChatAIRequirements {
        let baseURL = try makeBaseURL(from: agent.serverURLString)
        guard var components = URLComponents(url: baseURL.appendingPathComponent("requirements"), resolvingAgainstBaseURL: false) else {
            throw ChatAIServiceError.invalidServerURL
        }

        components.queryItems = [URLQueryItem(name: "message", value: message)]
        guard let url = components.url else {
            throw ChatAIServiceError.invalidServerURL
        }

        let (data, response) = try await session.data(from: url)
        try validateServerResponse(response)

        do {
            return try decoder.decode(ChatAIRequirements.self, from: data)
        } catch {
            throw ChatAIServiceError.neuralNetwork
        }
    }

    func answer(for message: String, payload: ChatAIDataPayload, agent: ChatAIAgent) async throws -> String {
        let baseURL = try makeBaseURL(from: agent.serverURLString)
        guard var components = URLComponents(url: baseURL.appendingPathComponent("answer"), resolvingAgainstBaseURL: false) else {
            throw ChatAIServiceError.invalidServerURL
        }

        components.queryItems = [URLQueryItem(name: "message", value: message)]
        guard let url = components.url else {
            throw ChatAIServiceError.invalidServerURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(payload)

        let (data, response) = try await session.data(for: request)
        try validateServerResponse(response)

        do {
            let decoded = try decoder.decode(String.self, from: data)
            guard !decoded.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ChatAIServiceError.neuralNetwork
            }
            return decoded
        } catch let error as ChatAIServiceError {
            throw error
        } catch {
            throw ChatAIServiceError.neuralNetwork
        }
    }

    private func makeBaseURL(from string: String) throws -> URL {
        guard let url = URL(string: string.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme != nil,
              url.host != nil else {
            throw ChatAIServiceError.invalidServerURL
        }

        return url
    }

    private func validateServerResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw ChatAIServiceError.server
        }
    }
}
