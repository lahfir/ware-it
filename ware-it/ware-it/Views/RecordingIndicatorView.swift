//
//  RecordingIndicatorView.swift
//  ware-it
//
//  Recording status indicator with pulsing animation
//

import SwiftUI

/// Animated recording indicator
struct RecordingIndicatorView: View {
    
    let isRecording: Bool
    let isProcessing: Bool
    
    @State private var pulseScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 0.3
    
    var body: some View {
        HStack(spacing: 10) {
            if isRecording || isProcessing {
                ZStack {
                    Circle()
                        .fill(indicatorColor)
                        .frame(width: 8, height: 8)
                        .blur(radius: 4)
                        .opacity(glowOpacity)
                        .scaleEffect(pulseScale * 1.5)
                    
                    Circle()
                        .fill(indicatorColor)
                        .frame(width: 8, height: 8)
                        .scaleEffect(pulseScale)
                }
                .animation(
                    isRecording ? 
                        .easeInOut(duration: 1.2).repeatForever(autoreverses: true) :
                        .easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                    value: pulseScale
                )
                .onAppear {
                    pulseScale = 1.4
                    glowOpacity = 0.6
                }
                .onChange(of: isRecording) { _, newValue in
                    pulseScale = newValue ? 1.4 : 1.2
                    glowOpacity = newValue ? 0.6 : 0.4
                }
                
                Text(statusText)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(indicatorColor.opacity(0.9))
            }
        }
        .frame(height: 24)
    }
    
    /// Indicator color based on state
    private var indicatorColor: Color {
        if isRecording {
            return Color(red: 1.0, green: 0.3, blue: 0.4)
        } else if isProcessing {
            return Color(red: 1.0, green: 0.7, blue: 0.3)
        }
        return .gray
    }
    
    /// Status text based on state
    private var statusText: String {
        if isRecording {
            return "RECORDING"
        } else if isProcessing {
            return "PROCESSING"
        }
        return ""
    }
}

#Preview {
    VStack(spacing: 20) {
        RecordingIndicatorView(isRecording: true, isProcessing: false)
        RecordingIndicatorView(isRecording: false, isProcessing: true)
    }
    .padding()
}

