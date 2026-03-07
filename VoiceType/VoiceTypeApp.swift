//
//  VoiceTypeApp.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/5/26.
//

import SwiftUI

@main
struct VoiceTypeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
