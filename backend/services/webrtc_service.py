"""
WebRTC peer connection management service.

Handles WebRTC peer connections, data channel communication,
and message routing for real-time audio streaming conversations.
"""

import asyncio
import json
import uuid
from typing import Dict, Optional, Callable
from aiortc import RTCPeerConnection, RTCSessionDescription, RTCDataChannel
from aiortc.contrib.media import MediaRecorder

from services.ai_service import AIService
from services.tts_service import TTSService
from utils.audio_processor import encode_audio_chunk


class WebRTCPeer:
    """
    Represents a single WebRTC peer connection.

    Manages the lifecycle of a peer connection including data channels,
    message handling, and integration with AI/TTS services.
    """

    def __init__(self, peer_id: str, pc: RTCPeerConnection):
        self.peer_id = peer_id
        self.pc = pc
        self.data_channel: Optional[RTCDataChannel] = None
        self.ai_service = AIService()
        self.tts_service = TTSService()
        self.is_processing = False

    async def send_message(self, message_type: str, data: str):
        """
        Sends a JSON message through the data channel.

        Args:
            message_type: Type of message to send
            data: Message data payload
        """
        if self.data_channel and self.data_channel.readyState == "open":
            message = json.dumps({"type": message_type, "data": data})
            self.data_channel.send(message)

    async def handle_transcription(self, transcription: str):
        """
        Processes user transcription and generates AI response.

        Args:
            transcription: Transcribed text from user
        """
        if self.is_processing:
            await self.send_message("error", "Already processing a request")
            return

        self.is_processing = True

        try:
            await self.send_message("transcription_echo", transcription)
            await self.send_message("status", "Thinking...")

            ai_response = await self.ai_service.generate_response(transcription)
            print(f"🤖 AI response for {self.peer_id}: '{ai_response}'")

            await self.send_message("status", "Speaking...")

            words = ai_response.split()
            words_per_chunk = 2
            word_index = 0

            async for audio_chunk in self.tts_service.text_to_speech_stream(
                ai_response
            ):
                if word_index < len(words):
                    chunk_words = words[word_index : word_index + words_per_chunk]
                    text_chunk = " ".join(chunk_words)
                    word_index += words_per_chunk

                    await self.send_message("ai_response_text_chunk", text_chunk)

                encoded_chunk = encode_audio_chunk(audio_chunk)
                await self.send_message("audio_response_chunk", encoded_chunk)

                await asyncio.sleep(0.1)

            if word_index < len(words):
                remaining_text = " ".join(words[word_index:])
                await self.send_message("ai_response_text_chunk", remaining_text)

            await self.send_message(
                "audio_response_complete", "Audio playback complete"
            )
            print(f"✅ Response complete for {self.peer_id}")

        except Exception as e:
            print(f"❌ Error processing transcription for {self.peer_id}: {e}")
            await self.send_message("error", f"Processing error: {str(e)}")
        finally:
            self.is_processing = False

    async def handle_message(self, message_data: str):
        """
        Handles incoming data channel messages.

        Args:
            message_data: JSON message string from client
        """
        try:
            message = json.loads(message_data)
            message_type = message.get("type")
            data = message.get("data", "")

            if message_type == "transcription":
                print(f"📝 Received transcription from {self.peer_id}: '{data}'")
                if data and data.strip():
                    await self.handle_transcription(data)
                else:
                    await self.send_message("error", "Empty transcription")

            elif message_type == "reset":
                self.ai_service.reset_conversation()
                await self.send_message("reset_complete", "Conversation reset")
                print(f"🔄 Conversation reset for {self.peer_id}")

        except json.JSONDecodeError as e:
            print(f"❌ Invalid JSON from {self.peer_id}: {e}")
            await self.send_message("error", "Invalid message format")
        except Exception as e:
            print(f"❌ Error handling message from {self.peer_id}: {e}")
            await self.send_message("error", str(e))

    async def close(self):
        """
        Closes the peer connection and cleans up resources.
        """
        try:
            await self.pc.close()
            print(f"🔌 Closed peer connection: {self.peer_id}")
        except Exception as e:
            print(f"❌ Error closing peer {self.peer_id}: {e}")


class WebRTCService:
    """
    Manages multiple WebRTC peer connections.

    Provides centralized management of peer connections for scalability.
    """

    def __init__(self):
        self.peers: Dict[str, WebRTCPeer] = {}

    async def create_peer_connection(self) -> tuple[str, RTCPeerConnection]:
        """
        Creates a new RTCPeerConnection with a unique peer ID.

        Returns:
            Tuple of (peer_id, RTCPeerConnection)
        """
        peer_id = str(uuid.uuid4())
        pc = RTCPeerConnection()

        peer = WebRTCPeer(peer_id, pc)
        self.peers[peer_id] = peer

        @pc.on("datachannel")
        def on_datachannel(channel: RTCDataChannel):
            """
            Handles incoming data channel from client.

            Args:
                channel: RTCDataChannel instance
            """
            print(f"📡 Data channel established for {peer_id}: {channel.label}")
            peer.data_channel = channel

            @channel.on("message")
            def on_message(message):
                """
                Handles messages received on data channel.

                Args:
                    message: Message data from client
                """
                asyncio.create_task(peer.handle_message(message))

            @channel.on("close")
            def on_close():
                """
                Handles data channel closure.
                """
                print(f"📴 Data channel closed for {peer_id}")

        @pc.on("connectionstatechange")
        async def on_connectionstatechange():
            """
            Monitors connection state changes.
            """
            print(f"🔗 Connection state for {peer_id}: {pc.connectionState}")
            if pc.connectionState in ["failed", "closed"]:
                await self.remove_peer(peer_id)

        print(f"✅ Created peer connection: {peer_id}")
        return peer_id, pc

    def get_peer(self, peer_id: str) -> Optional[WebRTCPeer]:
        """
        Retrieves a peer by ID.

        Args:
            peer_id: Unique peer identifier

        Returns:
            WebRTCPeer instance or None if not found
        """
        return self.peers.get(peer_id)

    async def remove_peer(self, peer_id: str):
        """
        Removes and closes a peer connection.

        Args:
            peer_id: Unique peer identifier
        """
        peer = self.peers.pop(peer_id, None)
        if peer:
            await peer.close()
            print(f"🗑️ Removed peer: {peer_id}")

    async def cleanup_all(self):
        """
        Closes all peer connections and cleans up resources.
        """
        for peer_id in list(self.peers.keys()):
            await self.remove_peer(peer_id)
        print("🧹 All peers cleaned up")
