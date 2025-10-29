"""
FastAPI backend for audio streaming and AI conversation.

Hybrid approach: WebSocket for client communication, WebRTC infrastructure for scalability.
"""

import json
import asyncio
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware

from api.v1.signaling import router as signaling_router
from services.ai_service import AIService
from services.tts_service import TTSService
from utils.audio_processor import encode_audio_chunk

app = FastAPI(title="Audio Streaming API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(signaling_router)

ai_service = AIService()
tts_service = TTSService()


@app.get("/")
async def root():
    """
    Health check endpoint.

    Returns:
        Status message confirming API is running
    """
    return {"status": "Audio Streaming API (Hybrid WebSocket/WebRTC) is running"}


@app.websocket("/ws/audio-stream")
async def audio_stream_endpoint(websocket: WebSocket):
    """
    WebSocket endpoint for text-based conversation with audio responses.

    Flow:
    1. Receives transcription from client (local speech recognition)
    2. Generates AI response
    3. Converts response to speech
    4. Streams audio back to client

    Args:
        websocket: WebSocket connection instance
    """
    await websocket.accept()
    print("✅ Client connected")

    try:
        while True:
            data = await websocket.receive_text()
            message = json.loads(data)

            if message["type"] == "transcription":
                transcription = message["data"]
                print(f"📝 Received transcription: '{transcription}'")

                if transcription and transcription.strip():
                    await process_transcription(websocket, transcription)
                else:
                    await websocket.send_text(
                        json.dumps({"type": "error", "data": "Empty transcription"})
                    )

            elif message["type"] == "reset":
                ai_service.reset_conversation()
                await websocket.send_text(
                    json.dumps({"type": "reset_complete", "data": "Conversation reset"})
                )
                print("🔄 Conversation reset")

    except WebSocketDisconnect:
        print("❌ Client disconnected")
    except Exception as e:
        print(f"❌ WebSocket error: {e}")
        try:
            await websocket.close()
        except:
            pass


async def process_transcription(websocket: WebSocket, transcription: str):
    """
    Processes transcription: generate AI response and synthesize speech.

    Args:
        websocket: WebSocket connection
        transcription: Transcribed text from user
    """
    try:
        await websocket.send_text(
            json.dumps({"type": "transcription_echo", "data": transcription})
        )

        await websocket.send_text(json.dumps({"type": "status", "data": "Thinking..."}))

        ai_response = await ai_service.generate_response(transcription)
        print(f"🤖 AI response: '{ai_response}'")

        await websocket.send_text(json.dumps({"type": "status", "data": "Speaking..."}))

        words = ai_response.split()
        words_per_chunk = 2
        word_index = 0

        async for audio_chunk in tts_service.text_to_speech_stream(ai_response):
            if word_index < len(words):
                chunk_words = words[word_index : word_index + words_per_chunk]
                text_chunk = " ".join(chunk_words)
                word_index += words_per_chunk

                await websocket.send_text(
                    json.dumps({"type": "ai_response_text_chunk", "data": text_chunk})
                )

            encoded_chunk = encode_audio_chunk(audio_chunk)
            await websocket.send_text(
                json.dumps({"type": "audio_response_chunk", "data": encoded_chunk})
            )

            await asyncio.sleep(0.1)

        if word_index < len(words):
            remaining_text = " ".join(words[word_index:])
            await websocket.send_text(
                json.dumps({"type": "ai_response_text_chunk", "data": remaining_text})
            )

        await websocket.send_text(
            json.dumps(
                {"type": "audio_response_complete", "data": "Audio playback complete"}
            )
        )
        print("✅ Response complete")

    except Exception as e:
        print(f"❌ Error processing transcription: {e}")
        await websocket.send_text(
            json.dumps({"type": "error", "data": f"Processing error: {str(e)}"})
        )


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="0.0.0.0", port=8000)
