import Foundation

enum ProviderPreset: String, CaseIterable, Codable {
    case deepseek
    case openai
    case openrouter
    case custom

    var displayName: String {
        switch self {
        case .deepseek: return "DeepSeek"
        case .openai: return "OpenAI"
        case .openrouter: return "OpenRouter"
        case .custom: return "Custom"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .deepseek: return "https://api.deepseek.com"
        case .openai: return "https://api.openai.com"
        case .openrouter: return "https://openrouter.ai/api"
        case .custom: return ""
        }
    }

    var defaultModel: String {
        switch self {
        case .deepseek: return "deepseek-chat"
        case .openai: return "gpt-4o"
        case .openrouter: return "openai/gpt-4o"
        case .custom: return ""
        }
    }
}

struct Settings: Codable {
    var provider: ProviderPreset = .deepseek
    var baseURL: String = ProviderPreset.deepseek.defaultBaseURL
    var model: String = ProviderPreset.deepseek.defaultModel
    var visionModel: String?
    var maxSteps: Int = 40
    var fps: Int = 4
    var captureWidth: Int = 1280
    var askBeforeRisky: Bool = true
    var inputPricePer1K: Double = 0.0
    var outputPricePer1K: Double = 0.0
}

final class SettingsStore {
    static let shared = SettingsStore()

    private(set) var settings: Settings

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultFileURL()
        self.settings = Settings()
        load()
    }

    var apiKey: String? {
        return KeychainStore.load() ?? ProcessInfo.processInfo.environment["OPENSKYDIVE_API_KEY"]
    }

    func setAPIKey(_ value: String) {
        if value.isEmpty {
            KeychainStore.delete()
        } else {
            KeychainStore.save(value)
        }
    }

    func update(_ mutate: (inout Settings) -> Void) {
        mutate(&settings)
        save()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(Settings.self, from: data) else { return }
        settings = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func defaultFileURL() -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent(".openskydive.json")
    }
}
