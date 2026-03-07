//
//  CustomPromptWindow.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/6/26.
//

import Cocoa
import SwiftUI

class CustomPromptWindowController {
    private var window: NSPanel?

    func show() {
        if let existing = window, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Personalized Style"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.center()

        let view = CustomPromptView {
            panel.close()
        }
        panel.contentView = NSHostingView(rootView: view)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        self.window = panel
    }
}

struct CustomPromptView: View {
    @State private var promptText: String = TranscriptionMode.personalizedStyle
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Personalized Style")
                .font(.headline)

            Text("Type in examples of your writing style so transcriptions sound like you.")
                .font(.caption)
                .foregroundColor(.secondary)

            TextEditor(text: $promptText)
                .font(.body)
                .frame(minHeight: 150)
                .border(Color.gray.opacity(0.3))

            HStack {
                Spacer()
                Button("Cancel") {
                    onDismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    TranscriptionMode.personalizedStyle = promptText
                    onDismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(minWidth: 350, minHeight: 250)
    }
}
