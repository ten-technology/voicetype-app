//
//  VoiceRecorder.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/5/26.
//

import Foundation
import AVFoundation
import AppKit
import ApplicationServices
import Combine
import WhisperKit
import FoundationModels

class VoiceRecorder: ObservableObject {
    @Published var isRecording = false
    @Published var isProcessing = false
    @Published var statusMessage = "Press the button to start recording"
    @Published var currentMode: TranscriptionMode = .transcribe

    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var whisperKit: WhisperKit?
    
    init() {
        Task {
            await loadWhisperModel()
        }
    }
    
    private func loadWhisperModel() async {
        await MainActor.run {
            self.statusMessage = "Loading Whisper model..."
        }
        
        do {
            // Initialize WhisperKit with the base model
            // Model will auto-download on first run (~150MB)
            print("🔄 Starting WhisperKit initialization...")
            whisperKit = try await WhisperKit(WhisperKitConfig(model: "openai_whisper-base.en"))
            print("✅ WhisperKit loaded successfully!")
            
            await MainActor.run {
                self.statusMessage = "Ready! Press the button to start recording"
            }
        } catch {
            print("❌ WhisperKit failed to load: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            
            await MainActor.run {
                self.statusMessage = "Failed to load Whisper model: \(error.localizedDescription)"
            }
        }
    }

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        print("🎙️ Attempting to start recording...")
        
        // Request microphone permission first (macOS)
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            print("🎤 Microphone permission granted: \(granted)")
            
            if !granted {
                DispatchQueue.main.async {
                    self.statusMessage = "Microphone access denied. Please enable in System Settings."
                }
                return
            }
            
            DispatchQueue.main.async {
                self.startRecordingAfterPermission()
            }
        }
    }
    
    private func startRecordingAfterPermission() {
        let fileName = UUID().uuidString + ".wav"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        self.recordingURL = url
        
        print("📁 Recording to: \(url.path)")

        // WAV format settings (Whisper works best with WAV)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            
            let didStart = audioRecorder?.record() ?? false
            print("🎙️ Recording started: \(didStart)")
            
            if didStart {
                isRecording = true
                statusMessage = "Listening..."
            } else {
                print("❌ Failed to start recording - record() returned false")
                statusMessage = "Failed to start recording"
            }
        } catch {
            print("❌ Recording error: \(error)")
            statusMessage = "Failed to start recording: \(error.localizedDescription)"
        }
    }

    private func stopRecording() {
        audioRecorder?.stop()
        isRecording = false
        isProcessing = true
        statusMessage = "Transcribing..."

        if let url = recordingURL {
            // Check if the audio file exists and has content
            if FileManager.default.fileExists(atPath: url.path) {
                do {
                    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
                    let fileSize = attributes[.size] as? UInt64 ?? 0
                    print("📁 Audio file exists at: \(url.path)")
                    print("📊 Audio file size: \(fileSize) bytes")
                    
                    if fileSize < 1000 {
                        print("⚠️ WARNING: Audio file is very small (\(fileSize) bytes) - might be empty!")
                    }
                } catch {
                    print("❌ Error checking file attributes: \(error)")
                }
            } else {
                print("❌ Audio file does NOT exist at: \(url.path)")
            }
            
            Task {
                await transcribeAudio(url: url)
            }
        }
    }

    private func transcribeAudio(url: URL) async {
        defer {
            self.isProcessing = false
        }

        guard let whisperKit = whisperKit else {
            self.statusMessage = "Whisper model not loaded"
            return
        }

        do {
            print("🎤 Starting transcription...")

            // Transcribe the audio file
            let results = try await whisperKit.transcribe(audioPath: url.path)

            print("📝 Transcription results count: \(results.count)")

            // Extract the transcribed text from all segments
            let transcribedText = results.map { $0.text }.joined(separator: " ")

            print("✨ TRANSCRIBED TEXT: '\(transcribedText)'")
            print("📊 Text length: \(transcribedText.count) characters")

            if !transcribedText.isEmpty {
                let finalText: String
                if currentMode != .transcribe {
                    await MainActor.run {
                        self.statusMessage = "Processing with AI..."
                    }
                    do {
                        finalText = try await processWithLLM(transcribedText, mode: currentMode)
                    } catch {
                        print("❌ LLM processing error: \(error)")
                        finalText = transcribedText
                    }
                } else {
                    finalText = transcribedText
                }
                await MainActor.run {
                    self.statusMessage = "Typing text..."
                    self.typeText(finalText)
                }
            } else {
                print("⚠️ Transcription was empty - no speech detected")
                await MainActor.run {
                    self.statusMessage = "No speech detected"
                }
            }
        } catch {
            print("❌ Transcription error: \(error)")
            await MainActor.run {
                self.statusMessage = "Transcription failed: \(error.localizedDescription)"
            }
        }
    }

    private func processWithLLM(_ text: String, mode: TranscriptionMode) async throws -> String {
        guard let systemPrompt = mode.systemPrompt else { return text }

        print("🤖 Processing with LLM (mode: \(mode.displayName))...")
        let session = LanguageModelSession(instructions: systemPrompt)
        let response = try await session.respond(to: "Rewrite the following text:\n\n\(text)")
        let result = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        print("🤖 LLM result: '\(result)'")
        return result.isEmpty ? text : result
    }

    private func typeText(_ text: String) {
        print("⌨️ Preparing to paste text: '\(text)'")

        // Small delay to allow popover to close first
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            // Save current clipboard
            let pasteboard = NSPasteboard.general
            let oldContents = pasteboard.string(forType: .string)

            // Copy transcribed text to clipboard
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)

            // Simulate ⌘V
            let source = CGEventSource(stateID: .hidSystemState)
            let vKeyCode: CGKeyCode = 9
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true)
            keyDown?.flags = .maskCommand
            keyDown?.post(tap: .cgSessionEventTap)

            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false)
            keyUp?.flags = .maskCommand
            keyUp?.post(tap: .cgSessionEventTap)

            print("✅ Pasted text via clipboard!")

            // Restore old clipboard after delay to ensure paste completes
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if let old = oldContents {
                    pasteboard.clearContents()
                    pasteboard.setString(old, forType: .string)
                }
                self.statusMessage = "Done! Ready for next recording"
            }
        }
    }
}

