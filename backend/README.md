# Audio Streaming Backend

FastAPI backend with WebRTC for real-time communication, AI response generation, and text-to-speech conversion.

## Setup

1. Install dependencies:

   ```bash
   pip install -r requirements.txt
   ```

2. Create a `.env` file with your OpenAI API key:

   ```bash
   cp .env.example .env
   # Edit .env and add your OPENAI_API_KEY
   ```

3. Run the server:

   ```bash
   python main.py
   ```

Or with uvicorn directly:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

## API Endpoints

### Health Check: `GET /`

Returns server status.

### Signaling Endpoints

#### `POST /api/v1/signaling/offer`

Handles WebRTC offer from client and returns answer.

**Request:**

```json
{
  "sdp": "v=0\r\no=...",
  "type": "offer"
}
```

**Response:**

```json
{
  "peer_id": "uuid-string",
  "sdp": "v=0\r\no=...",
  "type": "answer"
}
```

#### `POST /api/v1/signaling/ice`

Exchanges ICE candidates for NAT traversal.

**Request:**

```json
{
  "peer_id": "uuid-string",
  "candidate": "candidate:...",
  "sdp_mid": "data",
  "sdp_m_line_index": 0
}
```

#### `DELETE /api/v1/signaling/peer/{peer_id}`

Disconnects and cleans up a peer connection.

### Data Channel Messages

Once WebRTC connection is established, messages are sent via data channel.

**Client → Server:**

- `transcription`: User's transcribed text (from local speech recognition)
- `reset`: Reset conversation history

**Server → Client:**

- `transcription_echo`: Echo of received transcription
- `status`: Status updates ("Thinking...", "Speaking...")
- `ai_response_text_chunk`: Streamed AI response text
- `audio_response_chunk`: TTS audio chunks (base64 encoded MP3)
- `audio_response_complete`: Signal audio playback complete
- `error`: Error messages

## Architecture

- `main.py` - FastAPI app and signaling routes
- `api/v1/signaling.py` - WebRTC signaling endpoints
- `core/config.py` - Configuration and settings
- `services/` - Business logic services
  - `webrtc_service.py` - WebRTC peer connection management
  - `ai_service.py` - GPT response generation
  - `tts_service.py` - Text-to-speech conversion
- `utils/` - Helper utilities
  - `audio_processor.py` - Audio format conversion

## Scalability

The architecture uses stateless HTTP signaling, enabling:

- Horizontal scaling with load balancers
- Multiple concurrent peer connections
- Independent peer lifecycle management
- Cloud deployment ready (AWS, GCP, Azure)
