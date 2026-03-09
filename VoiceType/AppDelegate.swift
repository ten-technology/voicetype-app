//
//  AppDelegate.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/5/26.
//

import Cocoa
import SwiftUI
import Combine
import StoreKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    let voiceRecorder = VoiceRecorder()
    let shortcutManager = ShortcutManager()
    private let cursorOverlay = CursorOverlayWindow()
    private let customPromptController = CustomPromptWindowController()
    private let shortcutCaptureController = ShortcutCaptureWindowController()
    private var cancellables = Set<AnyCancellable>()
    private var globalMonitor: Any?
    private var localMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)

        // Create the status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "VoiceType")?.withSymbolConfiguration(config)
            button.action = #selector(handleStatusBarClick)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        // Create the popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 200)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(
            rootView: ContentView(recorder: voiceRecorder, shortcutManager: shortcutManager)
        )

        // Update menu bar icon when recording state changes
        voiceRecorder.$isRecording
            .receive(on: RunLoop.main)
            .sink { [weak self] isRecording in
                let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .medium)
                let image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "VoiceType")?.withSymbolConfiguration(config)
                self?.statusItem?.button?.image = image
                self?.statusItem?.button?.contentTintColor = isRecording ? .red : nil

                if isRecording {
                    self?.cursorOverlay.showRecording()
                }
            }
            .store(in: &cancellables)

        // Show/hide cursor overlay for processing state
        voiceRecorder.$isProcessing
            .receive(on: RunLoop.main)
            .sink { [weak self] isProcessing in
                guard let self else { return }
                if isProcessing && !self.voiceRecorder.isRecording {
                    self.cursorOverlay.showProcessing()
                } else if !isProcessing {
                    self.cursorOverlay.hideOverlay()
                }
            }
            .store(in: &cancellables)

        // Register global shortcut
        registerEventMonitors()

        // Re-register monitors after system wake (they can be dropped during sleep)
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    private func registerEventMonitors() {
        if let globalMonitor = globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor = localMonitor { NSEvent.removeMonitor(localMonitor) }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleKeyEvent(event) == true {
                return nil
            }
            return event
        }
    }

    @objc private func systemDidWake() {
        registerEventMonitors()
    }

    @discardableResult
    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        guard !event.isARepeat, shortcutManager.matches(event) else {
            return false
        }

        voiceRecorder.toggleRecording()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let globalMonitor = globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        if let localMonitor = localMonitor {
            NSEvent.removeMonitor(localMonitor)
        }
    }

    @objc func handleStatusBarClick() {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if let button = statusItem?.button {
            if popover?.isShown == true {
                popover?.performClose(nil)
            } else {
                popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }

    // MARK: - Menu

    private func showMenu() {
        let menu = NSMenu()

        // Mode section header
        let modeHeader = NSMenuItem(title: "Mode", action: nil, keyEquivalent: "")
        modeHeader.isEnabled = false
        menu.addItem(modeHeader)
        menu.addItem(NSMenuItem.separator())

        for mode in TranscriptionMode.allCases {
            let item = NSMenuItem(title: mode.displayName, action: #selector(selectMode(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode.rawValue
            item.state = (voiceRecorder.currentMode == mode) ? .on : .off
            menu.addItem(item)
        }

        let editPersona = NSMenuItem(title: "Edit Personalized Style...", action: #selector(openCustomPrompt), keyEquivalent: "")
        editPersona.target = self
        menu.addItem(editPersona)

        menu.addItem(NSMenuItem.separator())

        // Shortcut section header
        let shortcutHeader = NSMenuItem(title: "Shortcut", action: nil, keyEquivalent: "")
        shortcutHeader.isEnabled = false
        menu.addItem(shortcutHeader)
        menu.addItem(NSMenuItem.separator())

        for preset in ShortcutConfig.presets {
            let item = NSMenuItem(title: preset.displayString, action: #selector(selectShortcut(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset
            item.state = (shortcutManager.current == preset) ? .on : .off
            menu.addItem(item)
        }

        // Custom shortcut slot
        if let custom = shortcutManager.customShortcut {
            let item = NSMenuItem(title: custom.displayString, action: #selector(selectShortcut(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = custom
            item.state = (shortcutManager.current == custom) ? .on : .off
            menu.addItem(item)
        } else {
            let placeholder = NSMenuItem(title: "Custom", action: nil, keyEquivalent: "")
            placeholder.isEnabled = false
            menu.addItem(placeholder)
        }

        let editCustom = NSMenuItem(title: "Edit Custom Shortcut...", action: #selector(openShortcutCapture), keyEquivalent: "")
        editCustom.target = self
        menu.addItem(editCustom)

        // TODO: Uncomment once app is published to the App Store and replace YOUR_APP_ID
        // menu.addItem(NSMenuItem.separator())
        // let reviewItem = NSMenuItem(title: "Add Review...", action: #selector(requestAppReview), keyEquivalent: "")
        // reviewItem.target = self
        // menu.addItem(reviewItem)

        menu.addItem(NSMenuItem.separator())

        let restartItem = NSMenuItem(title: "Restart VoiceType", action: #selector(restartApp), keyEquivalent: "r")
        restartItem.target = self
        menu.addItem(restartItem)

        let quitItem = NSMenuItem(title: "Quit VoiceType", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func restartApp() {
        let url = Bundle.main.bundleURL
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = [url.path]
        task.launch()
        NSApp.terminate(nil)
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let mode = TranscriptionMode(rawValue: rawValue) else { return }
        voiceRecorder.currentMode = mode
    }

    @objc private func selectShortcut(_ sender: NSMenuItem) {
        guard let config = sender.representedObject as? ShortcutConfig else { return }
        shortcutManager.update(config)
    }

    @objc private func openCustomPrompt() {
        customPromptController.show()
    }

    @objc private func openShortcutCapture() {
        shortcutCaptureController.show(shortcutManager: shortcutManager)
    }

    // TODO: Uncomment once app is published to the App Store and replace YOUR_APP_ID
    // @objc private func requestAppReview() {
    //     guard let writeReviewURL = URL(string: "https://apps.apple.com/app/idYOUR_APP_ID?action=write-review") else { return }
    //     NSWorkspace.shared.open(writeReviewURL)
    // }
}
