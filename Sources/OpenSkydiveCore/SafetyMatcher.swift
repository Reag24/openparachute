import Foundation

public enum SafetyMatcher {
    public static let keywords = [
        "delete", "send", "submit", "purchase", "pay",
        "confirm", "erase", "format", "uninstall", "logout", "quit"
    ]

    public static func containsKeyword(_ text: String) -> Bool {
        let lower = text.lowercased()
        for keyword in keywords {
            if matches(keyword, in: lower) { return true }
        }
        return false
    }

    public static func isDestructive(_ action: AgentAction) -> Bool {
        switch action {
        case .type(let text):
            return containsKeyword(text)
        case .key(let keys):
            return containsKeyword(keys)
        case .annotate(let text, _):
            return containsKeyword(text)
        case .done(let summary):
            return containsKeyword(summary)
        case .click, .move, .scroll, .wait:
            return false
        }
    }

    private static func matches(_ keyword: String, in text: String) -> Bool {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: keyword) + "\\b"
        return text.range(of: pattern, options: [.regularExpression]) != nil
    }
}
