"""
Transcription service using OpenAI Whisper API.

This service handles speech-to-text transcription of audio data using
OpenAI's Whisper model for accurate and fast transcription.
"""

import io
from openai import OpenAI
from core.config import settings


class TranscriptionService:
    """
    Service for transcribing audio to text using OpenAI Whisper.
    
    Attributes:
        client: OpenAI API client instance
    """
    
    def __init__(self):
        self.client = OpenAI(api_key=settings.openai_api_key)
    
    async def transcribe_audio(self, audio_bytes: bytes, 
                              filename: str = "audio.wav") -> str:
        """
        Transcribes audio data to text using Whisper API.
        
        Args:
            audio_bytes: WAV format audio data
            filename: Name for the audio file (required by API)
            
        Returns:
            Transcribed text from the audio
            
        Raises:
            Exception: If transcription fails
        """
        try:
            audio_file = io.BytesIO(audio_bytes)
            audio_file.name = filename
            
            transcript = self.client.audio.transcriptions.create(
                model="whisper-1",
                file=audio_file,
                language="en"
            )
            
            return transcript.text
        except Exception as e:
            print(f"Transcription error: {e}")
            raise

