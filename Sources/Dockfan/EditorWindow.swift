//
//  EditorWindow.swift
//  Dockfan
//

import AppKit
import SwiftUI

/// The editor's window. Droppy runs as an accessory app, so showing the
/// window brings Droppy forward on the Space the user is looking at.
@MainActor
final class EditorWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let store: GroupStore

    init(store: GroupStore) {
        self.store = store
    }

    func show() {
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 1140, height: 740),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered, defer: false
            )
            window.title = "Dockfan"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            // An empty unified toolbar: the titlebar grows to 52pt, the traffic
            // lights move down and in, and the window takes the large corner
            // Droppy's Settings has, so the inset sidebar sits concentric in it.
            let toolbar = NSToolbar(identifier: "DockfanEditor")
            toolbar.showsBaselineSeparator = false
            window.toolbar = toolbar
            window.toolbarStyle = .unified
            // Not by its background: that would swallow the drags that reorder apps
            // and groups. The (transparent) titlebar still moves the window.
            window.isMovableByWindowBackground = false
            window.isReleasedWhenClosed = false
            window.backgroundColor = .windowBackgroundColor
            window.contentMinSize = NSSize(width: 1000, height: 660)
            window.contentView = NSHostingView(rootView: EditorView(store: store))
            window.delegate = self
            // Without this the window opens on the Space Droppy last used.
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            window.setFrameAutosaveName("DockfanEditor")
            if !window.setFrameUsingName("DockfanEditor") { window.center() }
            self.window = window
        }
        store.refreshDockState()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        store.refreshDockState()
    }

    func close() {
        window?.delegate = nil
        window?.close()
        window = nil
    }
}
