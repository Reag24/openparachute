import Carbon
import CoreGraphics
import Foundation

public struct KeyChord: Equatable {
    public let keyCode: CGKeyCode
    public let modifiers: CGEventFlags
    public let character: String

    public init(keyCode: CGKeyCode, modifiers: CGEventFlags, character: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.character = character
    }
}

public enum KeyChordParser {
    public static func parse(_ input: String) -> KeyChord? {
        let parts = input
            .lowercased()
            .split(separator: "+")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard !parts.isEmpty else { return nil }

        var modifiers: CGEventFlags = []
        var keyPart: String?
        for part in parts {
            switch part {
            case "cmd", "command":
                modifiers.insert(.maskCommand)
            case "shift":
                modifiers.insert(.maskShift)
            case "alt", "option":
                modifiers.insert(.maskAlternate)
            case "ctrl", "control":
                modifiers.insert(.maskControl)
            default:
                guard keyPart == nil else { return nil }
                keyPart = part
            }
        }
        guard let key = keyPart, let code = keyCode(for: key) else { return nil }
        return KeyChord(keyCode: code, modifiers: modifiers, character: key)
    }

    private static func keyCode(for key: String) -> CGKeyCode? {
        if let code = letterKeyCodes[key] { return CGKeyCode(code) }
        if let code = digitKeyCodes[key] { return CGKeyCode(code) }
        if let code = specialKeyCodes[key] { return CGKeyCode(code) }
        return nil
    }

    private static let letterKeyCodes: [String: Int] = [
        "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D,
        "e": kVK_ANSI_E, "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H,
        "i": kVK_ANSI_I, "j": kVK_ANSI_J, "k": kVK_ANSI_K, "l": kVK_ANSI_L,
        "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O, "p": kVK_ANSI_P,
        "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
        "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X,
        "y": kVK_ANSI_Y, "z": kVK_ANSI_Z
    ]

    private static let digitKeyCodes: [String: Int] = [
        "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
        "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7,
        "8": kVK_ANSI_8, "9": kVK_ANSI_9
    ]

    private static let specialKeyCodes: [String: Int] = [
        "return": kVK_Return, "enter": kVK_Return,
        "tab": kVK_Tab,
        "space": kVK_Space, " ": kVK_Space,
        "esc": kVK_Escape, "escape": kVK_Escape,
        "delete": kVK_Delete, "backspace": kVK_Delete,
        "forwarddelete": kVK_ForwardDelete, "del": kVK_ForwardDelete,
        "up": kVK_UpArrow, "down": kVK_DownArrow,
        "left": kVK_LeftArrow, "right": kVK_RightArrow,
        "home": kVK_Home, "end": kVK_End,
        "pageup": kVK_PageUp, "pagedown": kVK_PageDown,
        "f1": kVK_F1, "f2": kVK_F2, "f3": kVK_F3, "f4": kVK_F4,
        "f5": kVK_F5, "f6": kVK_F6, "f7": kVK_F7, "f8": kVK_F8,
        "f9": kVK_F9, "f10": kVK_F10, "f11": kVK_F11, "f12": kVK_F12,
        "=": kVK_ANSI_Equal, "-": kVK_ANSI_Minus,
        "[": kVK_ANSI_LeftBracket, "]": kVK_ANSI_RightBracket,
        ";": kVK_ANSI_Semicolon, "'": kVK_ANSI_Quote,
        ",": kVK_ANSI_Comma, ".": kVK_ANSI_Period, "/": kVK_ANSI_Slash,
        "\\": kVK_ANSI_Backslash, "`": kVK_ANSI_Grave
    ]
}
