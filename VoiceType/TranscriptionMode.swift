//
//  TranscriptionMode.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/5/26.
//

import Foundation

enum TranscriptionMode: String, CaseIterable {
    case transcribe
    case cleanup
    case professional
    case friendly
    case funny
    case custom

    static var allCases: [TranscriptionMode] {
        [.transcribe, .cleanup, .professional, .friendly, .funny, .custom]
    }

    var displayName: String {
        switch self {
        case .transcribe: return "Just Transcribe"
        case .cleanup: return "Clean Up"
        case .professional: return "Professional"
        case .friendly: return "Friendly"
        case .funny: return "Funny"
        case .custom: return "Custom"
        }
    }

    var systemPrompt: String? {
        switch self {
        case .transcribe:
            return nil
        case .cleanup:
            return "You are a silent text editor. The user will give you transcribed speech. Fix grammar, punctuation, and remove filler words (um, uh, like, you know). Keep the original meaning and tone. Output ONLY the cleaned text. Do NOT include any preamble, introduction, labels, or commentary such as 'Here's the rewritten text'. Just the text itself, nothing else."
        case .professional:
            return "You are a silent text rewriter. The user will give you transcribed speech. Rewrite it in a professional, formal tone suitable for business communication. Keep the original meaning. Output ONLY the rewritten text. Do NOT include any preamble, introduction, labels, or commentary such as 'Here's the rewritten text'. Just the text itself, nothing else."
        case .friendly:
            return "You are a silent text rewriter. The user will give you transcribed speech. Rewrite it in a casual, warm, and approachable tone. Keep the original meaning. Output ONLY the rewritten text. Do NOT include any preamble, introduction, labels, or commentary such as 'Here's the rewritten text'. Just the text itself, nothing else."
        case .funny:
            return "You are a silent comedy rewriter. The user will give you transcribed speech. Rewrite it to be humorous and entertaining while preserving the core message. Output ONLY the rewritten text. Do NOT include any preamble, introduction, labels, or commentary such as 'Here's the rewritten text'. Just the text itself, nothing else."
        case .custom:
            let prompt = TranscriptionMode.customPrompt
            return prompt.isEmpty ? nil : prompt
        }
    }

    private static let customPromptKey = "custom_persona_prompt"

    static var customPrompt: String {
        get { UserDefaults.standard.string(forKey: customPromptKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: customPromptKey) }
    }
}
