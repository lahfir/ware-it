//
//  WebSocketService.swift
//  ware-it
//
//  WebSocket service for bidirectional communication with backend
//

import Foundation
import Combine

/// Service for managing WebSocket connections to the backend
class WebSocketService: NSObject, ObservableObject {
    
    @Published var isConnected = false
    @Published var connectionError: String?
    
    private var webSocketTask: URLSessionWebSocketTask?
    private let serverURL: URL
    
    var onMessageReceived: ((DataChannelMessage) -> Void)?
    
    /// Initializes the WebSocket service with server URL
    ///
    /// - Parameter urlString: WebSocket server URL
    init(urlString: String = "ws://127.0.0.1:8000/ws/audio-stream") {
        guard let url = URL(string: urlString) else {
            fatalError("Invalid WebSocket URL")
        }
        self.serverURL = url
        super.init()
    }
    
    /// Connects to the WebSocket server
    func connect() {
        let session = URLSession(
            configuration: .default,
            delegate: self,
            delegateQueue: OperationQueue()
        )
        
        webSocketTask = session.webSocketTask(with: serverURL)
        webSocketTask?.resume()
        isConnected = true
        receiveMessage()
    }
    
    /// Disconnects from the WebSocket server
    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        isConnected = false
    }
    
    /// Sends a message to the server
    ///
    /// - Parameter message: DataChannelMessage to send
    func sendMessage(_ message: DataChannelMessage) {
        guard let jsonData = try? JSONEncoder().encode(message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return
        }
        
        let message = URLSessionWebSocketTask.Message.string(jsonString)
        webSocketTask?.send(message) { error in
            if let error = error {
                print("WebSocket send error: \(error)")
            }
        }
    }
    
    /// Receives messages from the server
    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleReceivedText(text)
                case .data(let data):
                    self.handleReceivedData(data)
                @unknown default:
                    break
                }
                self.receiveMessage()
                
            case .failure(let error):
                print("WebSocket receive error: \(error)")
                DispatchQueue.main.async {
                    self.isConnected = false
                    self.connectionError = error.localizedDescription
                }
            }
        }
    }
    
    /// Handles received text messages
    ///
    /// - Parameter text: JSON text message
    private func handleReceivedText(_ text: String) {
        guard let data = text.data(using: .utf8),
              let message = try? JSONDecoder().decode(DataChannelMessage.self, from: data) else {
            return
        }
        
        DispatchQueue.main.async {
            self.onMessageReceived?(message)
        }
    }
    
    /// Handles received binary data messages
    ///
    /// - Parameter data: Binary message data
    private func handleReceivedData(_ data: Data) {
        print("Received binary data: \(data.count) bytes")
    }
}

extension WebSocketService: URLSessionWebSocketDelegate {
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        DispatchQueue.main.async {
            self.isConnected = true
            self.connectionError = nil
        }
    }
    
    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        DispatchQueue.main.async {
            self.isConnected = false
        }
    }
}

