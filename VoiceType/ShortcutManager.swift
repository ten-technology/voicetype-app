//
//  ShortcutManager.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/6/26.
//

import Cocoa
import Combine

struct ShortcutConfig: Equatable {
    let keyCode: UInt16
    let modifierFlags: NSEvent.ModifierFlags

    var displayString: String {
        var parts: [String] = []
        if modifierFlags.contains(.control) { parts.append("⌃") }
        if modifierFlags.contains(.option) { parts.append("⌥") }
        if modifierFlags.contains(.shift) { parts.append("⇧") }
        if modifierFlags.contains(.command) { parts.append("⌘") }
        parts.append(keyName)
        return parts.joined()
    }

    private var keyName: String {
        switch keyCode {
        case 0: return "A"
        case 1: return "S"
        case 2: return "D"
        case 3: return "F"
        case 4: return "H"
        case 5: return "G"
        case 6: return "Z"
        case 7: return "X"
        case 8: return "C"
        case 9: return "V"
        case 11: return "B"
        case 12: return "Q"
        case 13: return "W"
        case 14: return "E"
        case 15: return "R"
        case 16: return "Y"
        case 17: return "T"
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 22: return "6"
        case 23: return "5"
        case 24: return "="
        case 25: return "9"
        case 26: return "7"
        case 27: return "-"
        case 28: return "8"
        case 29: return "0"
        case 30: return "]"
        case 31: return "O"
        case 32: return "U"
        case 33: return "["
        case 34: return "I"
        case 35: return "P"
        case 37: return "L"
        case 38: return "J"
        case 40: return "K"
        case 41: return ";"
        case 43: return ","
        case 44: return "/"
        case 45: return "N"
        case 46: return "M"
        case 47: return "."
        case 49: return "Space"
        default: return "Key\(keyCode)"
        }
    }

    static let presets: [ShortcutConfig] = [
        ShortcutConfig(keyCode: 15, modifierFlags: .control),                              // ⌃R
        ShortcutConfig(keyCode: 15, modifierFlags: .option),                               // ⌥R
        ShortcutConfig(keyCode: 15, modifierFlags: [.command, .shift]),                     // ⌘⇧R
        ShortcutConfig(keyCode: 49, modifierFlags: [.control, .shift]),                     // ⌃⇧Space
    ]

    static let `default` = presets[0]
}

class ShortcutManager: ObservableObject {
    @Published var current: ShortcutConfig
    @Published var savedCustomShortcuts: [ShortcutConfig] = []

    private static let keyCodeKey = "shortcut_keyCode"
    private static let modifierFlagsKey = "shortcut_modifierFlags"
    private static let savedCustomKey = "saved_custom_shortcuts"

    init() {
        if let storedKeyCode = UserDefaults.standard.object(forKey: ShortcutManager.keyCodeKey) as? UInt16,
           let storedFlags = UserDefaults.standard.object(forKey: ShortcutManager.modifierFlagsKey) as? UInt {
            current = ShortcutConfig(keyCode: storedKeyCode, modifierFlags: NSEvent.ModifierFlags(rawValue: storedFlags))
        } else {
            current = .default
        }
        savedCustomShortcuts = ShortcutManager.loadSavedCustomShortcuts()
    }

    func update(_ config: ShortcutConfig) {
        current = config
        UserDefaults.standard.set(config.keyCode, forKey: ShortcutManager.keyCodeKey)
        UserDefaults.standard.set(config.modifierFlags.rawValue, forKey: ShortcutManager.modifierFlagsKey)

        // Save custom shortcuts that aren't presets
        if !ShortcutConfig.presets.contains(config) && !savedCustomShortcuts.contains(config) {
            savedCustomShortcuts.append(config)
            ShortcutManager.saveSavedCustomShortcuts(savedCustomShortcuts)
        }
    }

    private static func loadSavedCustomShortcuts() -> [ShortcutConfig] {
        guard let data = UserDefaults.standard.array(forKey: savedCustomKey) as? [[String: UInt]] else { return [] }
        return data.compactMap { dict in
            guard let keyCode = dict["keyCode"], let flags = dict["flags"] else { return nil }
            return ShortcutConfig(keyCode: UInt16(keyCode), modifierFlags: NSEvent.ModifierFlags(rawValue: flags))
        }
    }

    private static func saveSavedCustomShortcuts(_ shortcuts: [ShortcutConfig]) {
        let data = shortcuts.map { ["keyCode": UInt($0.keyCode), "flags": $0.modifierFlags.rawValue] }
        UserDefaults.standard.set(data, forKey: savedCustomKey)
    }

    func matches(_ event: NSEvent) -> Bool {
        let relevantFlags: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
        let eventFlags = event.modifierFlags.intersection(relevantFlags)
        let configFlags = current.modifierFlags.intersection(relevantFlags)
        return event.keyCode == current.keyCode && eventFlags == configFlags
    }
}
