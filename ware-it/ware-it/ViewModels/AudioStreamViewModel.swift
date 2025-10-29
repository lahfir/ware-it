//
//  AudioStreamViewModel.swift
//  ware-it
//
//  View model for managing audio streaming state and logic
//

import Foundation
import Combine

/// View model managing the audio streaming workflow and UI state
class AudioStreamViewModel: ObservableObject {
    @Published var messages: [ConversationMessage] = []
    @Published var isRecording = false
    @Published var isProcessing = false
    @Published var statusMessage = "Ready"
    @Published var audioLevel: Float = 0.0
    @Published var connectionError: String?
    
    private let webSocketService: WebSocketService
    private let speechService: SpeechRecognitionService
    let playbackService: AudioPlaybackService
    
    private var cancellables = Set<AnyCancellable>()
    private var currentAIMessageId: UUID?
    private var liveUserMessageId: UUID?
    
    /// Initializes the view model with required services
    init() {
        self.webSocketService = WebSocketService()
        self.speechService = SpeechRecognitionService()
        self.playbackService = AudioPlaybackService()
        
        setupBindings()
        connectToServer()
        requestPermissions()
    }
    
    /// Requests necessary permissions
    private func requestPermissions() {
        speechService.requestPermission { [weak self] granted in
            if granted {
                print("✅ All permissions granted (Speech + Microphone)")
            } else {
                print("❌ Permissions denied")
                DispatchQueue.main.async {
                    self?.statusMessage = "Permissions denied"
                    self?.connectionError = "Microphone and Speech Recognition permissions are required"
                }
            }
        }
    }
    
    /// Sets up bindings between services and view model
    private func setupBindings() {
        webSocketService.onMessageReceived = { [weak self] message in
            self?.handleMessage(message)
        }
        
        speechService.onTranscriptionComplete = { [weak self] transcription in
            self?.sendTranscription(transcription)
        }
        
        speechService.onPartialTranscription = { [weak self] partial in
            self?.updateLiveUserMessage(text: partial)
        }
        
        speechService.$audioLevel
            .receive(on: DispatchQueue.main)
            .sink { [weak self] level in
                self?.audioLevel = level
            }
            .store(in: &cancellables)
        
        speechService.$isRecording
            .receive(on: DispatchQueue.main)
            .sink { [weak self] recording in
                self?.isRecording = recording
            }
            .store(in: &cancellables)
        
        playbackService.$audioLevel
            .receive(on: DispatchQueue.main)
            .sink { [weak self] level in
                if self?.isProcessing == true {
                    self?.audioLevel = level
                }
            }
            .store(in: &cancellables)
    }
    
    /// Connects to WebSocket server
    private func connectToServer() {
        webSocketService.connect()
        statusMessage = "Connecting..."
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            if self?.webSocketService.isConnected == true {
                self?.statusMessage = "Ready"
            } else {
                self?.statusMessage = "Connection failed"
                self?.connectionError = "Could not connect to server"
            }
        }
    }
    
    /// Toggles recording state
    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    /// Starts audio recording and speech recognition
    private func startRecording() {
        print("🎤 Attempting to start recording... isProcessing=\(isProcessing), isRecording=\(isRecording)")
        
        guard !isProcessing else {
            print("⚠️ Cannot start recording: still processing")
            return
        }
        
        liveUserMessageId = nil
        do {
            try speechService.startRecording()
            statusMessage = "Listening..."
            print("✅ Recording started successfully")
        } catch {
            print("❌ Failed to start recording: \(error)")
            statusMessage = "Recording error"
        }
    }
    
    /// Stops recording
    private func stopRecording() {
        speechService.stopRecording()
        statusMessage = "Processing..."
    }
    
    /// Updates or creates live user message as transcription happens
    ///
    /// - Parameter text: Partial transcription text
    private func updateLiveUserMessage(text: String) {
        if let messageId = liveUserMessageId,
           let index = messages.firstIndex(where: { $0.id == messageId }) {
            messages[index].text = text
        } else {
            let newMessage = ConversationMessage(
                text: text,
                isUser: true,
                timestamp: Date()
            )
            messages.append(newMessage)
            liveUserMessageId = newMessage.id
        }
    }
    
    /// Sends transcription to server
    ///
    /// - Parameter transcription: Transcribed text
    private func sendTranscription(_ transcription: String) {
        if let messageId = liveUserMessageId,
           let index = messages.firstIndex(where: { $0.id == messageId }) {
            messages[index].text = transcription
        } else {
            addMessage(text: transcription, isUser: true)
        }
        
        liveUserMessageId = nil
        playbackService.clearBuffer()
        isProcessing = true
        
        let message = DataChannelMessage(type: .transcription, data: transcription)
        webSocketService.sendMessage(message)
    }
    
    /// Handles messages received from server
    ///
    /// - Parameter message: Received DataChannelMessage
    private func handleMessage(_ message: DataChannelMessage) {
        let messageType = MessageType(rawValue: message.type)
        
        switch messageType {
        case .transcriptionEcho:
            break
            
        case .aiResponseTextChunk:
            appendToAIMessage(text: message.data)
            
        case .audioResponseChunk:
            if let audioData = AudioUtils.base64ToData(message.data) {
                playbackService.appendAndPlay(audioData)
            }
            
        case .audioResponseComplete:
            playbackService.startPlayback()
            currentAIMessageId = nil
            isProcessing = false
            statusMessage = "Ready"
            
        case .status:
            statusMessage = message.data
            
        case .error:
            statusMessage = "Error: \(message.data)"
            isProcessing = false
            currentAIMessageId = nil
            liveUserMessageId = nil
            
        default:
            break
        }
    }
    
    /// Appends text to current AI message or creates new one
    ///
    /// - Parameter text: Text chunk to append
    private func appendToAIMessage(text: String) {
        if let messageId = currentAIMessageId,
           let index = messages.firstIndex(where: { $0.id == messageId }) {
            // Add space only if there's existing text and new text doesn't start with punctuation
            let separator = messages[index].text.isEmpty ? "" : " "
            messages[index].text += separator + text
        } else {
            let newMessage = ConversationMessage(
                text: text,
                isUser: false,
                timestamp: Date()
            )
            messages.append(newMessage)
            currentAIMessageId = newMessage.id
        }
    }
    
    /// Adds a message to the conversation
    ///
    /// - Parameters:
    ///   - text: Message text
    ///   - isUser: Whether message is from user
    private func addMessage(text: String, isUser: Bool) {
        let message = ConversationMessage(
            text: text,
            isUser: isUser,
            timestamp: Date()
        )
        messages.append(message)
    }
    
    /// Resets the conversation
    func resetConversation() {
        messages.removeAll()
        playbackService.stop()
        currentAIMessageId = nil
        
        let message = DataChannelMessage(type: .reset, data: "")
        webSocketService.sendMessage(message)
        
        statusMessage = "Conversation reset"
    }
}
