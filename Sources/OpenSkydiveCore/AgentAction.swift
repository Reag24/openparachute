import CoreGraphics
import Foundation

public enum AgentAction: Equatable {
    case click(x: Double, y: Double, button: String, clicks: Int)
    case move(x: Double, y: Double)
    case type(text: String)
    case key(keys: String)
    case scroll(dx: Double, dy: Double)
    case wait(ms: Int)
    case annotate(text: String, box: CGRect?)
    case done(summary: String)
}

public enum ActionParser {
    public static func parse(_ text: String) -> [AgentAction] {
        var actions: [AgentAction] = []
        for candidate in extractBalancedValues(text) {
            guard let data = candidate.data(using: .utf8) else { continue }
            guard let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { continue }
            if let array = json as? [Any] {
                for element in array {
                    if let obj = element as? [String: Any], let action = action(from: obj) {
                        actions.append(action)
                    }
                }
            } else if let obj = json as? [String: Any], let action = action(from: obj) {
                actions.append(action)
            }
        }
        return actions
    }

    private static func action(from obj: [String: Any]) -> AgentAction? {
        guard let type = obj["action"] as? String else { return nil }
        switch type.lowercased() {
        case "click":
            return .click(
                x: number(obj["x"]) ?? 0,
                y: number(obj["y"]) ?? 0,
                button: obj["button"] as? String ?? "left",
                clicks: intValue(obj["clicks"]) ?? 1
            )
        case "move":
            return .move(x: number(obj["x"]) ?? 0, y: number(obj["y"]) ?? 0)
        case "type":
            return .type(text: obj["text"] as? String ?? "")
        case "key":
            return .key(keys: obj["keys"] as? String ?? "")
        case "scroll":
            return .scroll(dx: number(obj["dx"]) ?? 0, dy: number(obj["dy"]) ?? 0)
        case "wait":
            return .wait(ms: intValue(obj["ms"]) ?? intValue(obj["duration"]) ?? 0)
        case "annotate":
            return .annotate(text: obj["text"] as? String ?? "", box: rect(from: obj["box"]))
        case "done":
            return .done(summary: obj["summary"] as? String ?? "")
        default:
            return nil
        }
    }

    private static func rect(from value: Any?) -> CGRect? {
        if let array = value as? [Any] {
            let nums = array.compactMap { number($0) }
            guard nums.count >= 4 else { return nil }
            return CGRect(x: nums[0], y: nums[1], width: nums[2], height: nums[3])
        }
        if let dict = value as? [String: Any],
           let x = number(dict["x"]),
           let y = number(dict["y"]),
           let w = number(dict["w"] ?? dict["width"]),
           let h = number(dict["h"] ?? dict["height"]) {
            return CGRect(x: x, y: y, width: w, height: h)
        }
        return nil
    }

    private static func number(_ value: Any?) -> Double? {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let n = value as? NSNumber { return n.doubleValue }
        if let s = value as? String { return Double(s) }
        return nil
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let i = value as? Int { return i }
        if let n = value as? NSNumber { return n.intValue }
        if let s = value as? String { return Int(s) }
        return nil
    }

    private static func extractBalancedValues(_ text: String) -> [String] {
        let chars = Array(text)
        var results: [String] = []
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "{" || c == "[" {
                if let (substring, next) = balancedSubstring(chars, start: i) {
                    results.append(substring)
                    i = next
                } else {
                    i += 1
                }
            } else {
                i += 1
            }
        }
        return results
    }

    private static func balancedSubstring(_ chars: [Character], start: Int) -> (String, Int)? {
        let open = chars[start]
        let close: Character = open == "{" ? "}" : "]"
        var depth = 0
        var inString = false
        var escaped = false
        var i = start
        while i < chars.count {
            let c = chars[i]
            if inString {
                if escaped {
                    escaped = false
                } else if c == "\\" {
                    escaped = true
                } else if c == "\"" {
                    inString = false
                }
            } else if c == "\"" {
                inString = true
            } else if c == open {
                depth += 1
            } else if c == close {
                depth -= 1
                if depth == 0 {
                    return (String(chars[start...i]), i + 1)
                }
            }
            i += 1
        }
        return nil
    }
}
