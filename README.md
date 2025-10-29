# Ware-It Audio Streaming Assistant

A minimalistic macOS audio streaming assistant with real-time transcription, AI responses, and text-to-speech capabilities.

## Features

- **Real-time Communication**: WebSocket for client communication
- **Local Speech Recognition**: On-device speech-to-text using Apple's Speech framework
- **AI Responses**: GPT-4 powered conversational AI
- **Text-to-Speech**: Natural-sounding voice responses streamed from backend
- **Floating Window**: Always-on-top, centered popup interface
- **Waveform Visualization**: Animated audio level display
- **Enterprise-grade UI**: Clean, minimalistic design with dark mode support
- **Scalable Backend**: WebRTC-ready infrastructure for future expansion

## Project Structure

```
ware-it/
├── backend/                    # FastAPI backend
│   ├── main.py                # Application entry point with WebSocket
│   ├── api/v1/                # REST API endpoints
│   │   └── signaling.py       # WebRTC signaling (for future)
│   ├── core/                  # Configuration
│   ├── services/              # Business logic
│   │   ├── webrtc_service.py  # WebRTC infrastructure (ready)
│   │   ├── ai_service.py      # AI conversation
│   │   └── tts_service.py     # Text-to-speech
│   └── utils/                 # Audio processing
├── ware-it/                   # macOS Swift app
│   └── ware-it/
│       ├── Models/            # Data models
│       ├── Views/             # UI components
│       ├── ViewModels/        # State management
│       ├── Services/          # Audio & networking
│       │   ├── WebSocketService.swift
│       │   ├── SpeechRecognitionService.swift
│       │   └── AudioPlaybackService.swift
│       └── Utils/             # Helper functions
```

## Setup

### Backend Setup

1. Navigate to the backend directory:

```bash
cd backend
```

2. Install Python dependencies:

```bash
pip install -r requirements.txt
```

3. Create `.env` file with your OpenAI API key:

```bash
echo "OPENAI_API_KEY=your_api_key_here" > .env
```

4. Start the backend server:

```bash
python main.py
```

The server will run on `http://localhost:8000`

### Frontend Setup

1. Open the Xcode project:

```bash
open ware-it/ware-it.xcodeproj
```

2. Configure microphone and speech recognition permissions in `Info.plist`:

   - Add `NSMicrophoneUsageDescription` key with description
   - Add `NSSpeechRecognitionUsageDescription` key with description

3. Build and run the app from Xcode (⌘R)

## Usage

1. **Start Backend**: Run the Python backend server first
2. **Launch App**: Start the macOS application
3. **Record**: Click the microphone button to start recording
4. **Listen**: Speak your message
5. **Stop**: Click the stop button to end recording
6. **Receive**: View transcription and hear AI response

### Controls

- **Microphone Button**: Start/stop recording
- **Reset Button**: Clear conversation history
- **Window**: Drag to move, stays on top of other windows

## Architecture

### Backend (FastAPI) - Hybrid Approach

- **WebSocket Endpoint**: `/ws/audio-stream` for client communication
- **WebRTC Infrastructure**: Ready for future peer-to-peer features
  - Signaling endpoints available for WebRTC clients
  - Scalable peer connection management
- **Processing Pipeline**: Receive Transcription → Generate AI Response → TTS → Stream Audio
- **Services**: Modular design with separate services for each function
- **Scalability**: Backend infrastructure supports horizontal scaling

### Frontend (Swift/macOS)

- **MVVM Pattern**: Clean separation of concerns
- **WebSocket Communication**: Reliable bidirectional messaging
- **Local Speech Recognition**: Apple's Speech framework for on-device transcription
- **Services Layer**: Reusable audio and networking services
- **Reactive UI**: Combine framework for state management
- **Native APIs**: AVFoundation for audio processing

## Communication Flow

### Connection Establishment

1. Client connects to WebSocket endpoint
2. WebSocket connection established
3. Bidirectional communication ready

### Message Format

WebSocket messages use JSON format:

```json
{
  "type": "transcription | ai_response_text_chunk | audio_response_chunk | status | error",
  "data": "text_or_base64_encoded_audio",
  "timestamp": 1234567890
}
```

### Message Types

- `transcription` - User's transcribed speech (client → server)
- `transcription_echo` - Echo of transcription (server → client)
- `ai_response_text_chunk` - Streamed AI response text (server → client)
- `audio_response_chunk` - Base64 encoded audio chunks (server → client)
- `audio_response_complete` - Signal that audio is complete (server → client)
- `status` - Status updates like "Thinking..." (server → client)
- `reset` - Reset conversation (client → server)
- `error` - Error messages (server → client)

## Requirements

- **Backend**:
  - Python 3.8+
  - FastAPI with WebSocket support
  - aiortc library (for WebRTC infrastructure)
  - OpenAI API key
- **Frontend**:
  - macOS 13.0+
  - Xcode 15.0+
- **Permissions**:
  - Microphone access
  - Speech recognition access

## Development

### Code Standards

- Maximum 400 lines per file
- Comprehensive docstrings
- No inline comments (self-documenting code)
- SOLID principles
- DRY (Don't Repeat Yourself)

### Testing

Run backend locally and test with frontend app. Monitor WebSocket messages for debugging.

### Debugging Tips

- Check WebSocket connection state in console logs
- Monitor message flow in terminal (backend) and Xcode console (frontend)
- Verify audio playback and speech recognition
- Test conversation flow end-to-end

### Future Enhancements

The backend includes WebRTC infrastructure for potential future features:

- Peer-to-peer audio streaming
- Multiple simultaneous connections
- WebRTC signaling endpoints ready for use

## License

MIT License
