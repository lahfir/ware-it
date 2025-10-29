"""
Configuration module for the FastAPI audio streaming backend.

This module loads environment variables and provides application-wide settings
for API keys, server configuration, and audio processing parameters.
"""

import os
from dotenv import load_dotenv

load_dotenv()


class Settings:
    """
    Application settings loaded from environment variables.
    
    Attributes:
        openai_api_key: API key for OpenAI services (Whisper & GPT)
        host: Server host address
        port: Server port number
        audio_sample_rate: Sample rate for audio processing (Hz)
        audio_channels: Number of audio channels (1 for mono)
        chunk_duration: Duration of audio chunks in seconds
    """
    
    def __init__(self):
        self.openai_api_key = os.getenv("OPENAI_API_KEY", "")
        self.host = os.getenv("HOST", "0.0.0.0")
        self.port = int(os.getenv("PORT", "8000"))
        
        self.audio_sample_rate = 16000
        self.audio_channels = 1
        self.chunk_duration = 0.5


settings = Settings()

