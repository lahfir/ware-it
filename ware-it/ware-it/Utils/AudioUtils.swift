//
//  AudioUtils.swift
//  ware-it
//
//  Audio processing utility functions
//

import Foundation
import AVFoundation

/// Utility functions for audio processing and conversion
struct AudioUtils {
    
    /// Converts PCM audio buffer to base64-encoded string
    ///
    /// - Parameter buffer: AVAudioPCMBuffer containing audio data
    /// - Returns: Base64-encoded string of PCM data, or nil if conversion fails
    static func bufferToBase64(_ buffer: AVAudioPCMBuffer) -> String? {
        guard let channelData = buffer.int16ChannelData else {
            return nil
        }
        
        let channelDataValue = channelData.pointee
        let channelDataArray = Array(UnsafeBufferPointer(
            start: channelDataValue,
            count: Int(buffer.frameLength)
        ))
        
        let data = Data(bytes: channelDataArray, count: channelDataArray.count * 2)
        return data.base64EncodedString()
    }
    
    /// Decodes base64-encoded audio data to Data
    ///
    /// - Parameter base64String: Base64-encoded audio string
    /// - Returns: Decoded audio data, or nil if decoding fails
    static func base64ToData(_ base64String: String) -> Data? {
        return Data(base64Encoded: base64String)
    }
    
    /// Configures audio session for recording and playback
    ///
    /// Note: On macOS, audio session configuration is automatic.
    /// This method exists for API compatibility but does nothing.
    static func configureAudioSession() throws {
        // On macOS, AVAudioSession is not available
        // Audio permissions are handled via Info.plist and system preferences
        // No explicit session configuration is needed
    }
}

