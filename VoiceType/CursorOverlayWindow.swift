//
//  CursorOverlayWindow.swift
//  VoiceType
//
//  Created by Taylor Edwin Nichols on 3/6/26.
//

import Cocoa
import SwiftUI
import Combine

class CursorOverlayWindow: NSWindow {
    private let hostingView: NSHostingView<CursorOverlayView>
    private let overlayModel = CursorOverlayModel()

    init() {
        hostingView = NSHostingView(rootView: CursorOverlayView(model: overlayModel))

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 32, height: 32),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .floating
        self.ignoresMouseEvents = true
        self.hasShadow = false
        self.collectionBehavior = [.canJoinAllSpaces, .stationary]
        self.contentView = hostingView
    }

    func showRecording() {
        overlayModel.icon = .recording
        positionNearCursor()
        orderFront(nil)
    }

    func showProcessing() {
        overlayModel.icon = .processing
        positionNearCursor()
        orderFront(nil)
    }

    func hideOverlay() {
        overlayModel.icon = .none
        orderOut(nil)
    }

    private func positionNearCursor() {
        let mouseLocation = NSEvent.mouseLocation
        // Offset to the right and slightly above the cursor
        let origin = NSPoint(x: mouseLocation.x + 16, y: mouseLocation.y + 8)
        setFrameOrigin(origin)
    }
}

enum CursorIcon {
    case none
    case recording
    case processing
}

class CursorOverlayModel: ObservableObject {
    @Published var icon: CursorIcon = .none
}

struct CursorOverlayView: View {
    @ObservedObject var model: CursorOverlayModel
    @State private var pulseOpacity = false

    var body: some View {
        Group {
            switch model.icon {
            case .none:
                EmptyView()
            case .recording:
                Image(systemName: "mic.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.red)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(.ultraThinMaterial)
                    )
            case .processing:
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 18))
                    .foregroundColor(.blue)
                    .opacity(pulseOpacity ? 0.3 : 1.0)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(.ultraThinMaterial)
                    )
                    .onAppear {
                        withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                            pulseOpacity = true
                        }
                    }
                    .onDisappear {
                        pulseOpacity = false
                    }
            }
        }
        .frame(width: 32, height: 32)
    }
}
