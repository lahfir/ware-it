//
//  FloatingWindowView.swift
//  ware-it
//
//  Main floating window UI with sick 3D transitions
//

import SwiftUI

/// Main view for the floating audio assistant window
struct FloatingWindowView: View {
    
    @StateObject private var viewModel = AudioStreamViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false
    
    var body: some View {
        ZStack {
            Color.black
            
            if !showSettings {
                mainView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            }
            
            if showSettings {
                SettingsView(onClose: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        showSettings = false
                    }
                })
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.95)),
                    removal: .opacity.combined(with: .scale(scale: 0.95))
                ))
            }
        }
        .frame(
            width: showSettings ? 800 : 700,
            height: showSettings ? 380 : 300
        )
        .background(Color.black)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(glowingBorder, lineWidth: 2)
        )
        .shadow(color: Color.cyan.opacity(0.3), radius: 20, x: 0, y: 0)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: showSettings)
        .onChange(of: showSettings) { _, newValue in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                centerWindow(width: newValue ? 800 : 700, height: newValue ? 380 : 300)
            }
        }
    }
    
    /// Centers the window on screen with new size
    private func centerWindow(width: CGFloat, height: CGFloat) {
        guard let window = NSApplication.shared.windows.first else { return }
        
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let x = screenRect.midX - width / 2
            let y = screenRect.midY + screenRect.height / 3
            
            window.setFrame(
                NSRect(x: x, y: y, width: width, height: height),
                display: true,
                animate: true
            )
        }
    }
    
    /// Main view content
    private var mainView: some View {
        VStack(spacing: 0) {
            headerSection
            
            Spacer()
            
            centerContent
            
            Spacer()
        }
    }
    
    /// Header section with control icons
    private var headerSection: some View {
        HStack {
            HStack(spacing: 16) {
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        showSettings = true
                    }
                }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(PlainButtonStyle())
                .help("Settings")
                
                Button(action: {}) {
                    Image(systemName: viewModel.isRecording ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(PlainButtonStyle())
                .help("Toggle audio")
            }
            
            Spacer()
            
            Button(action: {
                NSApplication.shared.keyWindow?.close()
            }) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.8), lineWidth: 2)
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
            .buttonStyle(PlainButtonStyle())
            .help("Close")
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
    
    /// Center content with waveform and text
    private var centerContent: some View {
        VStack(spacing: 24) {
            WaveformView(audioLevel: viewModel.audioLevel)
                .frame(height: 80)
                .padding(.horizontal, 60)
            
            VStack(spacing: 12) {
                // User message display
                if let userMessage = viewModel.messages.last(where: { $0.isUser }) {
                    Text(userMessage.text)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: 600)
                }
                
                // AI response display
                ScrollingTextView(
                    text: displayText,
                    playbackTime: viewModel.playbackService.currentPlaybackTime,
                    isPlaying: viewModel.playbackService.isPlaying
                )
                .frame(width: 640, height: 44)
                
                statusDots
            }
        }
        .onTapGesture {
            viewModel.toggleRecording()
        }
    }
    
    /// Status indicator dots
    private var statusDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<4) { index in
                Circle()
                    .fill(dotColor(for: index))
                    .frame(width: dotSize(for: index), height: dotSize(for: index))
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.15),
                        value: viewModel.isProcessing
                    )
            }
        }
        .opacity(viewModel.isProcessing || viewModel.isRecording ? 1.0 : 0.3)
    }
    
    /// Determines dot color based on state
    ///
    /// - Parameter index: Dot index
    /// - Returns: Dot color
    private func dotColor(for index: Int) -> Color {
        if viewModel.isRecording {
            return Color.red.opacity(0.8)
        } else if viewModel.isProcessing {
            return Color.cyan.opacity(0.8)
        } else {
            return Color.white.opacity(0.3)
        }
    }
    
    /// Determines dot size with animation
    ///
    /// - Parameter index: Dot index
    /// - Returns: Dot diameter
    private func dotSize(for index: Int) -> CGFloat {
        let baseSize: CGFloat = 8
        let maxSize: CGFloat = 12
        
        if viewModel.isProcessing || viewModel.isRecording {
            return maxSize
        }
        return baseSize
    }
    
    /// Display text based on current state
    private var displayText: String {
        // Show current AI message being streamed or last AI message
        if let lastAIMessage = viewModel.messages.last(where: { !$0.isUser }) {
            return lastAIMessage.text
        } else if viewModel.isRecording {
            return "Listening..."
        } else if viewModel.isProcessing {
            return "Thinking..."
        } else {
            return "Tap to speak"
        }
    }
    
    /// Glowing cyan border
    private var glowingBorder: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.0, green: 0.8, blue: 0.9),
                Color(red: 0.2, green: 0.6, blue: 1.0),
                Color(red: 0.0, green: 0.8, blue: 0.9)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

/// Message bubble component for conversation display
struct MessageBubble: View {
    let message: ConversationMessage
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if !message.isUser {
                Spacer(minLength: 30)
            }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(textColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(bubbleGradient)
                            .shadow(color: shadowColor, radius: 4, x: 0, y: 2)
                    )
                
                Text(timeString)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.horizontal, 4)
            }
            
            if message.isUser {
                Spacer(minLength: 30)
            }
        }
    }
    
    private var bubbleGradient: LinearGradient {
        if message.isUser {
            return LinearGradient(
                colors: [Color(red: 0.3, green: 0.5, blue: 1.0).opacity(0.3), Color(red: 0.2, green: 0.4, blue: 0.9).opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color.white.opacity(0.08), Color.white.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var textColor: Color {
        .white.opacity(0.95)
    }
    
    private var shadowColor: Color {
        message.isUser ? Color.blue.opacity(0.2) : Color.black.opacity(0.2)
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: message.timestamp)
    }
}

#Preview {
    FloatingWindowView()
}
