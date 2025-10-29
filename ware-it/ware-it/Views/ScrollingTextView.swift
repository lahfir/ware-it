//
//  ScrollingTextView.swift
//  ware-it
//
//  Clean text display with smooth updates
//

import SwiftUI

/// View that displays streaming text with smooth animations
struct ScrollingTextView: View {
    
    let text: String
    let playbackTime: TimeInterval
    let isPlaying: Bool
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(text)
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .padding(.horizontal, 16)
        }
        .frame(height: 44)
        .animation(.easeOut(duration: 0.15), value: text)
    }
}

#Preview {
    ScrollingTextView(
        text: "I'm sorry, but I can't read your emails. However, I can help you with drafting or organizing your emails. Want to try that?",
        playbackTime: 0.0,
        isPlaying: true
    )
    .frame(width: 700, height: 60)
    .background(Color.black)
}
