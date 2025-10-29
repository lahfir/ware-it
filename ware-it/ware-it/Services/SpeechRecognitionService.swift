//
//  SpeechRecognitionService.swift
//  ware-it
//
//  Local speech recognition using Apple's Speech framework
//

import Foundation
import Speech
import AVFoundation
import Combine

/// Service for local speech recognition using Apple's Speech framework
class SpeechRecognitionService: NSObject, ObservableObject {
    
    @Published var isRecording = false
    @Published var recognizedText = ""
    @Published var partialTranscription = ""
    @Published var audioLevel: Float = 0.0
    
    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    
    var onTranscriptionComplete: ((String) -> Void)?
    var onPartialTranscription: ((String) -> Void)?
    
    /// Requests speech recognition and microphone permissions
    func requestPermission(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { speechStatus in
            guard speechStatus == .authorized else {
                DispatchQueue.main.async {
                    completion(false)
                }
                return
            }
            
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async {
                    completion(granted)
                }
            }
        }
    }
    
    /// Starts recording and speech recognition
    func startRecording() throws {
        recognizedText = ""
        
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw NSError(domain: "SpeechRecognition", code: 1, userInfo: [NSLocalizedDescriptionKey: "Speech recognizer not available"])
        }
        
        let micPermission = AVCaptureDevice.authorizationStatus(for: .audio)
        guard micPermission == .authorized else {
            throw NSError(domain: "SpeechRecognition", code: 2, userInfo: [NSLocalizedDescriptionKey: "Microphone permission not granted. Status: \(micPermission.rawValue)"])
        }
        
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else { return }
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }
        
        recognitionRequest.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        print("🎙️ Audio format: \(recordingFormat)")
        print("🎙️ Sample rate: \(recordingFormat.sampleRate), channels: \(recordingFormat.channelCount)")
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            self?.updateAudioLevel(from: buffer)
        }
        
        audioEngine.prepare()
        try audioEngine.start()
        
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            
            if let error = error {
                print("❌ Recognition error: \(error.localizedDescription)")
            }
            
            if let result = result {
                let transcription = result.bestTranscription.formattedString
                
                DispatchQueue.main.async {
                    if result.isFinal {
                        self.recognizedText = transcription
                        self.partialTranscription = ""
                        print("✅ Final: '\(transcription)'")
                    } else {
                        self.partialTranscription = transcription
                        self.onPartialTranscription?(transcription)
                        print("⚡ Partial: '\(transcription)'")
                    }
                }
            }
            
            if error != nil || result?.isFinal == true {
                self.stopRecording()
            }
        }
        
        DispatchQueue.main.async {
            self.isRecording = true
        }
        
        print("✅ Started local speech recognition with microphone access")
    }
    
    /// Stops recording and completes transcription
    func stopRecording() {
        guard audioEngine != nil else {
            return
        }
        
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        
        recognitionRequest = nil
        recognitionTask = nil
        audioEngine = nil
        
        DispatchQueue.main.async {
            self.isRecording = false
            
            let finalText = !self.recognizedText.isEmpty ? self.recognizedText : self.partialTranscription
            
            if !finalText.isEmpty {
                self.onTranscriptionComplete?(finalText)
            }
            
            self.recognizedText = ""
            self.partialTranscription = ""
        }
        
        print("🛑 Stopped recording")
    }
    
    /// Updates audio level for visualization
    private func updateAudioLevel(from buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        
        let channelDataValue = channelData.pointee
        let channelDataArray = Array(UnsafeBufferPointer(
            start: channelDataValue,
            count: Int(buffer.frameLength)
        ))
        
        let peak = channelDataArray.map { abs($0) }.max() ?? 0
        let smoothedPeak = peak * 1.5
        let normalizedLevel = min(smoothedPeak, 1.0)
        
        DispatchQueue.main.async {
            self.audioLevel = normalizedLevel
        }
    }
}

