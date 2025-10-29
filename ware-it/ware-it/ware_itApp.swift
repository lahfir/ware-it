//
//  ware_itApp.swift
//  ware-it
//
//  Created by Lahfir on 10/27/25.
//

import SwiftUI

/// Main application entry point for the audio streaming assistant
@main
struct ware_itApp: App {
    
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            FloatingWindowView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

/// Application delegate for window configuration
class AppDelegate: NSObject, NSApplicationDelegate {
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        configureWindow()
    }
    
    /// Configures window to float on top and center on screen
    private func configureWindow() {
        guard let window = NSApplication.shared.windows.first else { return }
        
        window.level = .floating
        window.isMovable = true
        window.isMovableByWindowBackground = true
        
        window.styleMask = [.borderless, .fullSizeContentView]
        
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        
        window.setContentSize(NSSize(width: 700, height: 300))
        window.minSize = NSSize(width: 700, height: 300)
        window.maxSize = NSSize(width: 800, height: 380)
        
        window.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary
        ]
        
        centerWindowOnScreen(window)
    }
    
    /// Centers window on screen
    ///
    /// - Parameter window: Window to center
    private func centerWindowOnScreen(_ window: NSWindow) {
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let windowRect = window.frame
            
            let x = screenRect.midX - windowRect.width / 2
            let y = screenRect.midY + screenRect.height / 3
            
            window.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        return true
    }
}
