//
//  ShortcutCaptureWindow.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/6/26.
//

import Cocoa
import SwiftUI
import Combine

class ShortcutCaptureWindowController {
    private var window: NSPanel?
    private var monitor: Any?

    func show(shortcutManager: ShortcutManager) {
        if let existing = window, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let model = ShortcutCaptureModel()

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 160),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        panel.title = "Edit Custom Shortcut"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.center()

        let view = ShortcutCaptureView(model: model, onSave: { [weak self] config in
            shortcutManager.updateCustomShortcut(config)
            panel.close()
            self?.removeMonitor()
        }, onCancel: { [weak self] in
            panel.close()
            self?.removeMonitor()
        })

        panel.contentView = NSHostingView(rootView: view)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        // Capture key events in this panel
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak model] event in
            guard let model = model else { return event }
            let relevantFlags: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
            let flags = event.modifierFlags.intersection(relevantFlags)

            // Require at least one modifier
            guard !flags.isEmpty else { return nil }

            let config = ShortcutConfig(keyCode: event.keyCode, modifierFlags: flags)
            model.captured = config
            return nil // consume the event
        }

        self.window = panel
    }

    private func removeMonitor() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}

class ShortcutCaptureModel: ObservableObject {
    @Published var captured: ShortcutConfig?
}

struct ShortcutCaptureView: View {
    @ObservedObject var model: ShortcutCaptureModel
    let onSave: (ShortcutConfig) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Press your desired shortcut...")
                .font(.headline)

            Text(model.captured?.displayString ?? "Waiting...")
                .font(.system(size: 24, weight: .medium, design: .rounded))
                .foregroundColor(model.captured != nil ? .primary : .secondary)
                .frame(height: 40)

            HStack {
                Spacer()
                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Button("Save") {
                    if let config = model.captured {
                        onSave(config)
                    }
                }
                .disabled(model.captured == nil)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(width: 280, height: 140)
    }
}
