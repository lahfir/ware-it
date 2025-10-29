"""
Audio processing utilities for format conversion and manipulation.

This module provides functions to convert audio data between different formats,
particularly for handling base64-encoded audio from WebSocket connections.
"""

import base64
import io
import wave
import numpy as np
from typing import Optional


def decode_audio_chunk(base64_data: str, sample_rate: int = 16000) -> Optional[bytes]:
    """
    Decodes base64-encoded audio data into raw PCM bytes.

    Args:
        base64_data: Base64-encoded audio string
        sample_rate: Sample rate of the audio in Hz

    Returns:
        Raw PCM audio bytes, or None if decoding fails
    """
    try:
        audio_bytes = base64.b64decode(base64_data)
        return audio_bytes
    except Exception as e:
        print(f"Error decoding audio chunk: {e}")
        return None


def encode_audio_chunk(audio_bytes: bytes) -> str:
    """
    Encodes raw audio bytes to base64 string.

    Args:
        audio_bytes: Raw PCM audio bytes

    Returns:
        Base64-encoded audio string
    """
    return base64.b64encode(audio_bytes).decode("utf-8")


def create_wav_from_pcm(
    pcm_data: bytes, sample_rate: int = 16000, channels: int = 1
) -> bytes:
    """
    Creates a WAV file from raw PCM data.

    Args:
        pcm_data: Raw PCM audio data
        sample_rate: Sample rate in Hz
        channels: Number of audio channels

    Returns:
        Complete WAV file as bytes
    """
    wav_buffer = io.BytesIO()

    with wave.open(wav_buffer, "wb") as wav_file:
        wav_file.setnchannels(channels)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        wav_file.writeframes(pcm_data)

    wav_buffer.seek(0)
    return wav_buffer.read()


def pcm_to_numpy(pcm_data: bytes) -> np.ndarray:
    """
    Converts PCM bytes to numpy array for processing.

    Args:
        pcm_data: Raw PCM audio bytes (16-bit)

    Returns:
        Numpy array of audio samples
    """
    return np.frombuffer(pcm_data, dtype=np.int16)


def normalize_pcm_amplitude(pcm_data: bytes, target_peak: float = 0.5) -> bytes:
    """
    Normalizes 16-bit PCM audio to improve transcription quality.

    Args:
        pcm_data: Raw PCM audio bytes (int16 LE)
        target_peak: Target peak amplitude (0-1)

    Returns:
        Normalized PCM audio bytes
    """
    if not pcm_data or len(pcm_data) < 2:
        return pcm_data

    samples = np.frombuffer(pcm_data, dtype=np.int16).astype(np.float32)

    if samples.size == 0:
        return pcm_data

    peak = np.max(np.abs(samples))

    if peak < 100:
        return pcm_data

    max_int16 = 32767.0
    gain = (target_peak * max_int16) / peak

    gain = max(1.0, min(gain, 4.0))

    normalized = np.clip(samples * gain, -32768.0, 32767.0).astype(np.int16)
    return normalized.tobytes()
