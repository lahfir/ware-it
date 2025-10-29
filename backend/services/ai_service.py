"""
AI service for generating conversational responses.

This service uses OpenAI's GPT models to generate intelligent responses
based on transcribed user input.
"""

from openai import OpenAI
from core.config import settings


class AIService:
    """
    Service for generating AI responses using OpenAI GPT.

    Attributes:
        client: OpenAI API client instance
        conversation_history: List of conversation messages for context
    """

    def __init__(self):
        self.client = OpenAI(api_key=settings.openai_api_key)
        self.conversation_history = [
            {
                "role": "system",
                "content": "You are a helpful voice assistant. Provide clear, "
                "concise responses suitable for voice interaction. "
                "Keep responses brief and conversational.",
            }
        ]

    async def generate_response(self, user_message: str) -> str:
        """
        Generates an AI response based on user input.

        Args:
            user_message: The transcribed user message

        Returns:
            AI-generated response text

        Raises:
            Exception: If response generation fails
        """
        try:
            self.conversation_history.append({"role": "user", "content": user_message})

            response = self.client.chat.completions.create(
                model="gpt-4.1-nano",
                messages=self.conversation_history,
            )

            assistant_message = response.choices[0].message.content

            self.conversation_history.append(
                {"role": "assistant", "content": assistant_message}
            )

            if len(self.conversation_history) > 10:
                self.conversation_history = [
                    self.conversation_history[0]
                ] + self.conversation_history[-8:]

            return assistant_message
        except Exception as e:
            print(f"AI generation error: {e}")
            raise

    def reset_conversation(self):
        """Resets the conversation history to initial state."""
        self.conversation_history = [self.conversation_history[0]]
