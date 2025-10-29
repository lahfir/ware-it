//
//  WaveformView.swift
//  ware-it
//
//  Animated gradient pulse waveform visualization
//

import SwiftUI

/// Animated gradient pulse waveform visualization for audio levels
struct WaveformView: View {
    
    let audioLevel: Float
    let sampleCount: Int = 150
    
    @State private var phase: CGFloat = 0
    @State private var amplitude: CGFloat = 0.2
    
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let path = createWaveformPath(in: size)
                
                context.stroke(
                    path,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(red: 0.0, green: 0.9, blue: 0.9),
                            Color(red: 0.2, green: 0.6, blue: 1.0),
                            Color(red: 0.5, green: 0.4, blue: 1.0),
                            Color(red: 0.7, green: 0.3, blue: 0.95)
                        ]),
                        startPoint: CGPoint(x: 0, y: size.height / 2),
                        endPoint: CGPoint(x: size.width, y: size.height / 2)
                    ),
                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .onAppear {
            startAnimation()
        }
        .onChange(of: audioLevel) { _, newLevel in
            updateAmplitude(with: newLevel)
        }
    }
    
    /// Creates the waveform path with pulse effect
    ///
    /// - Parameter size: Canvas size
    /// - Returns: Waveform path
    private func createWaveformPath(in size: CGSize) -> Path {
        var path = Path()
        let midY = size.height / 2
        let width = size.width
        
        path.move(to: CGPoint(x: 0, y: midY))
        
        for i in 0..<sampleCount {
            let x = width * CGFloat(i) / CGFloat(sampleCount)
            let normalizedX = CGFloat(i) / CGFloat(sampleCount)
            
            let frequency1 = 2.0 * .pi * 3
            let frequency2 = 2.0 * .pi * 5
            let frequency3 = 2.0 * .pi * 7
            
            let wave1 = sin(normalizedX * frequency1 + phase)
            let wave2 = sin(normalizedX * frequency2 + phase * 1.3) * 0.4
            let wave3 = sin(normalizedX * frequency3 + phase * 0.7) * 0.2
            
            let pulseEffect = createPulseEffect(at: normalizedX)
            let combinedWave = (wave1 + wave2 + wave3) * amplitude * pulseEffect
            
            let y = midY + combinedWave * (size.height * 0.3)
            
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        return path
    }
    
    /// Creates pulse effect for waveform
    ///
    /// - Parameter position: Normalized position (0-1)
    /// - Returns: Pulse multiplier
    private func createPulseEffect(at position: CGFloat) -> CGFloat {
        let pulseCenter = 0.5
        let pulseWidth = 0.4
        let distance = abs(position - pulseCenter)
        
        if distance < pulseWidth {
            let normalized = distance / pulseWidth
            return 1.0 - (normalized * normalized) * 0.4
        }
        return 0.6
    }
    
    /// Starts continuous animation
    private func startAnimation() {
        withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) {
            phase = .pi * 4
        }
    }
    
    /// Updates amplitude based on audio level
    ///
    /// - Parameter level: Audio level (0-1)
    private func updateAmplitude(with level: Float) {
        let targetAmplitude = CGFloat(level) * 0.7 + 0.2
        withAnimation(.easeOut(duration: 0.05)) {
            amplitude = min(targetAmplitude, 1.0)
        }
    }
}

#Preview {
    WaveformView(audioLevel: 0.5)
        .frame(height: 100)
        .padding()
        .background(Color.black)
}

