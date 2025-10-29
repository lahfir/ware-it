//
//  AudioPlaybackService.swift
//  ware-it
//
//  TRUE streaming audio playback - plays as chunks arrive
//

import Foundation
import AVFoundation
import Combine

/// Service for real-time streaming audio playback
class AudioPlaybackService: NSObject, ObservableObject {
    
    @Published var isPlaying = false
    @Published var audioLevel: Float = 0.0
    @Published var currentPlaybackTime: TimeInterval = 0.0
    
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var levelTimer: Timer?
    private var playbackTimer: Timer?
    
    private var audioDataBuffer = Data()
    private var hasStartedPlaying = false
    private var isStreamComplete = false
    private let sampleRate: Double = 24000
    private let channels: AVAudioChannelCount = 1
    
    /// Clears the audio buffer for new response
    func clearBuffer() {
        stop()
        audioDataBuffer.removeAll()
        hasStartedPlaying = false
        isStreamComplete = false
        currentPlaybackTime = 0.0
        print("🔊 Audio buffer cleared")
    }
    
    /// Appends audio chunk and plays immediately
    ///
    /// - Parameter audioData: Audio data chunk in MP3 format
    func appendAndPlay(_ audioData: Data) {
        audioDataBuffer.append(audioData)
        
        // Start playback with first chunk
        if !hasStartedPlaying && audioDataBuffer.count >= 4096 {
            hasStartedPlaying = true
            startStreamingPlayback()
        } else if hasStartedPlaying {
            // Continue feeding more data
            scheduleNextChunk()
        }
    }
    
    /// Starts streaming playback with audio engine
    private func startStreamingPlayback() {
        setupAudioEngine()
        scheduleNextChunk()
        
        do {
            try audioEngine?.start()
            playerNode?.play()
            
            DispatchQueue.main.async {
                self.isPlaying = true
            }
            
            startLevelMonitoring()
            startPlaybackTracking()
            print("▶️ Started streaming audio playback")
            
        } catch {
            print("❌ Failed to start audio engine: \(error)")
        }
    }
    
    /// Sets up the audio engine
    private func setupAudioEngine() {
        audioEngine = AVAudioEngine()
        playerNode = AVAudioPlayerNode()
        
        guard let engine = audioEngine, let player = playerNode else { return }
        
        engine.attach(player)
        
        let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: channels,
            interleaved: false
        )!
        
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }
    
    /// Schedules the next audio chunk for playback
    private func scheduleNextChunk() {
        guard let player = playerNode, audioDataBuffer.count > 0 else { return }
        
        // Convert MP3 data to PCM buffer
        if let buffer = convertMP3ToPCMBuffer(audioDataBuffer) {
            player.scheduleBuffer(buffer) { [weak self] in
                // Buffer finished playing
                self?.checkIfPlaybackComplete()
            }
            audioDataBuffer.removeAll() // Clear processed data
        }
    }
    
    /// Checks if all playback is complete
    private func checkIfPlaybackComplete() {
        // If no more data in buffer and we've started playing, we're done
        if audioDataBuffer.isEmpty && hasStartedPlaying {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self = self else { return }
                
                // Double check player is not playing
                if let player = self.playerNode, !player.isPlaying {
                    self.stop()
                    print("✅ Playback complete")
                }
            }
        }
    }
    
    /// Converts MP3 data to PCM buffer
    ///
    /// - Parameter data: MP3 audio data
    /// - Returns: PCM buffer for playback
    private func convertMP3ToPCMBuffer(_ data: Data) -> AVAudioPCMBuffer? {
        do {
            // Write to temp file
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("chunk_\(UUID().uuidString).mp3")
            try data.write(to: tempURL)
            
            // Read as audio file
            let audioFile = try AVAudioFile(forReading: tempURL)
            let format = audioFile.processingFormat
            
            guard let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: AVAudioFrameCount(audioFile.length)
            ) else {
                try? FileManager.default.removeItem(at: tempURL)
                return nil
            }
            
            try audioFile.read(into: buffer)
            try? FileManager.default.removeItem(at: tempURL)
            
            return buffer
            
        } catch {
            print("❌ Error converting audio: \(error)")
            return nil
        }
    }
    
    /// Called when stream is complete
    func startPlayback() {
        // Already playing, just ensure any remaining data is scheduled
        if hasStartedPlaying {
            scheduleNextChunk()
        } else if audioDataBuffer.count > 0 {
            // Haven't started yet, start now
            hasStartedPlaying = true
            startStreamingPlayback()
        }
        print("✅ Stream complete")
    }
    
    /// Starts monitoring audio levels for visualization
    private func startLevelMonitoring() {
        levelTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { [weak self] _ in
            guard let self = self, let engine = self.audioEngine else { return }
            
            let mainMixer = engine.mainMixerNode
            let power = mainMixer.outputVolume
            let normalizedLevel = min(power * 2.5, 1.0)
            
            DispatchQueue.main.async {
                self.audioLevel = normalizedLevel
            }
        }
    }
    
    /// Starts tracking playback time
    private func startPlaybackTracking() {
        let startTime = Date()
        
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            let elapsed = Date().timeIntervalSince(startTime)
            
            DispatchQueue.main.async {
                self.currentPlaybackTime = elapsed
            }
        }
    }
    
    /// Stops audio playback and cleans up
    func stop() {
        playerNode?.stop()
        audioEngine?.stop()
        audioEngine = nil
        playerNode = nil
        
        levelTimer?.invalidate()
        levelTimer = nil
        playbackTimer?.invalidate()
        playbackTimer = nil
        
        hasStartedPlaying = false
        
        DispatchQueue.main.async {
            self.isPlaying = false
            self.audioLevel = 0.0
            self.currentPlaybackTime = 0.0
        }
    }
    
    /// Resets service state
    func reset() {
        stop()
        audioDataBuffer.removeAll()
    }
}
