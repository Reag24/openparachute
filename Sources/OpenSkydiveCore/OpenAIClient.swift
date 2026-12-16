import Foundation

struct ChatMessage {
    let role: String
    let content: [ChatPart]
}

enum ChatPart {
    case text(String)
    case image(base64: String, mediaType: String)
}

struct ChatResult {
    let content: String
    let promptTokens: Int
    let completionTokens: Int
}

final class OpenAIClient {
    let baseURL: String
    let apiKey: String
    let model: String

    init(baseURL: String, apiKey: String, model: String) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
    }

    func chatCompletion(
        messages: [ChatMessage],
        maxTokens: Int = 1024,
        temperature: Double = 0.2
    ) async throws -> ChatResult {
        let endpoint = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/chat/completions"
        guard let url = URL(string: endpoint) else {
            throw OpenAIClientError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": messages.map(encodeMessage),
            "max_tokens": maxTokens,
            "temperature": temperature
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OpenAIClientError.invalidResponse
        }
        guard http.statusCode >= 200 && http.statusCode < 300 else {
            throw OpenAIClientError.httpStatus(http.statusCode)
        }

        return try Self.parse(data)
    }

    private func encodeMessage(_ message: ChatMessage) -> [String: Any] {
        if message.content.count == 1, case .text(let text) = message.content[0] {
            return ["role": message.role, "content": text]
        }
        let parts = message.content.map { part -> [String: Any] in
            switch part {
            case .text(let text):
                return ["type": "text", "text": text]
            case .image(let base64, let mediaType):
                return [
                    "type": "image_url",
                    "image_url": ["url": "data:\(mediaType);base64,\(base64)"]
                ]
            }
        }
        return ["role": message.role, "content": parts]
    }

    private static func parse(_ data: Data) throws -> ChatResult {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [Any],
              let first = choices.first as? [String: Any],
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw OpenAIClientError.malformedResponse
        }

        var promptTokens = 0
        var completionTokens = 0
        if let usage = json["usage"] as? [String: Any] {
            promptTokens = usage["prompt_tokens"] as? Int ?? 0
            completionTokens = usage["completion_tokens"] as? Int ?? 0
        }
        return ChatResult(content: content, promptTokens: promptTokens, completionTokens: completionTokens)
    }
}

enum OpenAIClientError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case malformedResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid base URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpStatus(let code):
            return "Server returned HTTP \(code)"
        case .malformedResponse:
            return "Unexpected response format"
        }
    }
}
