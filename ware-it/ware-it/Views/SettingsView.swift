//
//  SettingsView.swift
//  ware-it
//
//  Settings view with integrations
//

import SwiftUI

/// Settings view for configuring integrations and preferences
struct SettingsView: View {
    
    let onClose: () -> Void
    
    @State private var googleConnected = false
    @State private var microsoftConnected = false
    
    var body: some View {
        VStack(spacing: 0) {
            headerSection
            
            VStack(spacing: 20) {
                integrationSection
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 24)
        }
        .background(Color.black)
    }
    
    /// Header section with close button
    private var headerSection: some View {
        HStack {
            Text("Settings")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
            
            Spacer()
            
            Button(action: onClose) {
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
        .padding(.horizontal, 32)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .background(Color.black)
    }
    
    /// Integration section
    private var integrationSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Integrations")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.9))
            
            VStack(spacing: 12) {
                integrationCard(
                    title: "Google",
                    subtitle: "Connect your Google account for Gmail and Calendar access",
                    icon: "envelope.fill",
                    isConnected: $googleConnected,
                    accentColor: Color(red: 0.26, green: 0.52, blue: 0.96)
                )
                
                integrationCard(
                    title: "Microsoft",
                    subtitle: "Connect your Microsoft account for Outlook and Office 365",
                    icon: "square.grid.2x2.fill",
                    isConnected: $microsoftConnected,
                    accentColor: Color(red: 0.0, green: 0.48, blue: 0.89)
                )
            }
        }
    }
    
    /// Integration card component
    private func integrationCard(
        title: String,
        subtitle: String,
        icon: String,
        isConnected: Binding<Bool>,
        accentColor: Color
    ) -> some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(accentColor.opacity(0.15))
                    .frame(width: 56, height: 56)
                
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(accentColor)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(2)
            }
            
            Spacer()
            
            Button(action: {
                isConnected.wrappedValue.toggle()
            }) {
                Text(isConnected.wrappedValue ? "Disconnect" : "Connect")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(isConnected.wrappedValue ? .red : accentColor)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isConnected.wrappedValue ? Color.red.opacity(0.5) : accentColor.opacity(0.5), lineWidth: 1.5)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill((isConnected.wrappedValue ? Color.red : accentColor).opacity(0.1))
                            )
                    )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }
}

#Preview {
    SettingsView(onClose: {})
}

