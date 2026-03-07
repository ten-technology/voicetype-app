//
//  ContentView.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/5/26.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var recorder: VoiceRecorder
    @ObservedObject var shortcutManager: ShortcutManager

    var body: some View {
        VStack(spacing: 20) {
            Text("VoiceType")
                .font(.title2)
                .fontWeight(.bold)

            Text("Mode: \(recorder.currentMode.displayName)")
                .font(.caption)
                .foregroundColor(.secondary)

            // Status text
            Text(recorder.statusMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            // Record button
            Button(action: {
                recorder.toggleRecording()
            }) {
                ZStack {
                    Circle()
                        .fill(recorder.isRecording ? Color.red : Color.accentColor)
                        .frame(width: 60, height: 60)

                    Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(.plain)

            if recorder.isRecording {
                Text("Recording... tap to stop")
                    .font(.caption2)
                    .foregroundColor(.red)
            }

            Text("\(shortcutManager.current.displayString) to toggle recording")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 300, height: 200)
    }
}
