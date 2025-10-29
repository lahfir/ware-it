//
//  AudioMessage.swift
//  ware-it
//
//  Models for WebRTC data channel communication
//

import Foundation

/// Message types for WebRTC data channel communication
enum MessageType: String, Codable {
    case transcription = "transcription"
    case transcriptionEcho = "transcription_echo"
    case aiResponseTextChunk = "ai_response_text_chunk"
    case audioResponseChunk = "audio_response_chunk"
    case audioResponseComplete = "audio_response_complete"
    case reset = "reset"
    case resetComplete = "reset_complete"
    case status = "status"
    case error = "error"
}

/// WebRTC data channel message structure
struct DataChannelMessage: Codable {
    let type: String
    let data: String
    let timestamp: Double?
    
    init(type: MessageType, data: String, timestamp: Double? = nil) {
        self.type = type.rawValue
        self.data = data
        self.timestamp = timestamp ?? Date().timeIntervalSince1970
    }
}

/// Legacy type alias for backward compatibility during migration
typealias AudioMessage = DataChannelMessage

/// Conversation message for UI display
struct ConversationMessage: Identifiable {
    let id: UUID
    var text: String
    let isUser: Bool
    let timestamp: Date
    
    init(id: UUID = UUID(), text: String, isUser: Bool, timestamp: Date = Date()) {
        self.id = id
        self.text = text
        self.isUser = isUser
        self.timestamp = timestamp
    }
}

