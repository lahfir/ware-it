"""
Text-to-speech service for converting text to audio.

This service uses OpenAI's TTS API to convert text responses into
natural-sounding speech audio.
"""

import io
from openai import OpenAI
from core.config import settings


class TTSService:
    """
    Service for converting text to speech using OpenAI TTS.

    Attributes:
        client: OpenAI API client instance
    """

    def __init__(self):
        self.client = OpenAI(api_key=settings.openai_api_key)

    async def text_to_speech(self, text: str, voice: str = "alloy") -> bytes:
        """
        Converts text to speech audio.

        Args:
            text: Text to convert to speech
            voice: Voice to use (alloy, echo, fable, onyx, nova, shimmer)

        Returns:
            Audio data in MP3 format as bytes

        Raises:
            Exception: If TTS conversion fails
        """
        try:
            response = self.client.audio.speech.create(
                model="tts-1", voice=voice, input=text, response_format="mp3"
            )

            audio_buffer = io.BytesIO()
            for chunk in response.iter_bytes(chunk_size=4096):
                audio_buffer.write(chunk)

            audio_buffer.seek(0)
            return audio_buffer.read()
        except Exception as e:
            print(f"TTS error: {e}")
            raise

    async def text_to_speech_stream(self, text: str, voice: str = "coral"):
        """
        Streams text to speech audio in chunks for real-time playback.

        Args:
            text: Text to convert to speech
            voice: Voice to use (coral recommended for clear, natural sound)

        Yields:
            Audio chunks as bytes

        Raises:
            Exception: If TTS streaming fails
        """
        try:
            response = self.client.audio.speech.create(
                model="gpt-4o-mini-tts",
                voice=voice,
                input=text,
                response_format="mp3",
                instructions="Speak in a clear, natural, and conversational tone.",
            )

            for chunk in response.iter_bytes(chunk_size=4096):
                yield chunk
        except Exception as e:
            print(f"TTS streaming error: {e}")
            raise
