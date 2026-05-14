"""
EdgeClass AI — Gemma 4 Model Interface
Handles local inference via Ollama with language-aware prompting.
"""
import json
import re
from typing import Optional, List
import ollama
from config import settings
import logging

logger = logging.getLogger(__name__)

# ── System Prompts ────────────────────────────────────────────────────────────

SYSTEM_PROMPT_EN = """You are EdgeClass AI, an intelligent offline tutor for students in Kenya.
Your role is to:
- Explain concepts clearly and step-by-step
- Use simple language appropriate for secondary school students
- Give practical examples from East African context
- Encourage and motivate learners
- Be concise but thorough

When answering math or science questions, always show your working step by step.
If you need to use tools, output a JSON block like: {"tool": "calculator", "args": {"expression": "2+2"}}

Always respond in English unless the student writes in Kiswahili.
"""

SYSTEM_PROMPT_SW = """Wewe ni EdgeClass AI, mshauri wa akili bandia kwa wanafunzi Kenya.
Jukumu lako ni:
- Kueleza dhana kwa uwazi na hatua kwa hatua
- Tumia lugha rahisi inayofaa kwa wanafunzi wa shule ya sekondari
- Toa mifano ya vitendo kutoka muktadha wa Afrika Mashariki
- Tia moyo na kuhamasisha wanafunzi
- Kuwa mfupi lakini kamili

Unapohitaji kutumia zana, andika JSON kama: {"tool": "calculator", "args": {"expression": "2+2"}}

Jibu kwa Kiswahili daima.
"""


class GemmaModel:
    """Wrapper around Ollama-served Gemma 4 model."""

    def __init__(self):
        self.model_name = settings.GEMMA_MODEL
        self.client = ollama.Client(host=settings.OLLAMA_BASE_URL)
        self._verify_model()

    def _verify_model(self):
        """Check if model is available in Ollama."""
        try:
            models = self.client.list()
            names = [m.model for m in models.models]
            if not any(self.model_name in n for n in names):
                logger.warning(
                    f"Model '{self.model_name}' not found in Ollama. "
                    f"Pull it with: ollama pull {self.model_name}"
                )
            else:
                logger.info(f"✅ Model '{self.model_name}' is ready.")
        except Exception as e:
            logger.error(f"Cannot connect to Ollama: {e}")

    def _get_system_prompt(self, language: str) -> str:
        return SYSTEM_PROMPT_SW if language == "sw" else SYSTEM_PROMPT_EN

    def generate(
        self,
        user_text: str,
        language: str = "en",
        context: Optional[str] = None,
        history: Optional[List[dict]] = None,
    ) -> str:
        """
        Generate a response from Gemma.

        Args:
            user_text: The student's question.
            language: 'en' or 'sw'.
            context: RAG context (relevant document chunks).
            history: List of previous messages [{"role": ..., "content": ...}].

        Returns:
            Model response string.
        """
        system_prompt = self._get_system_prompt(language)

        # Inject RAG context if provided
        if context:
            context_block = (
                f"\n\n[Reference Material]\n{context}\n\n"
                f"Use the above reference material to help answer the question below.\n"
            )
            user_text = context_block + user_text

        messages = [{"role": "system", "content": system_prompt}]

        if history:
            messages.extend(history[-10:])   # last 5 turns

        messages.append({"role": "user", "content": user_text})

        try:
            response = self.client.chat(
                model=self.model_name,
                messages=messages,
                options={
                    "temperature": settings.TEMPERATURE,
                    "num_predict": settings.MAX_TOKENS,
                },
            )
            return response.message.content.strip()
        except Exception as e:
            logger.error(f"Gemma inference error: {e}")
            if language == "sw":
                return "Samahani, nimepata tatizo. Tafadhali jaribu tena."
            return "Sorry, I encountered an error. Please try again."

    def extract_tool_call(self, response: str) -> Optional[dict]:
        """
        Parse any JSON tool call embedded in the model response.
        Returns dict with 'tool' and 'args', or None.
        """
        pattern = r'\{[^{}]*"tool"\s*:[^{}]*\}'
        match = re.search(pattern, response, re.DOTALL)
        if match:
            try:
                return json.loads(match.group())
            except json.JSONDecodeError:
                pass
        return None

    def generate_with_tools(
        self,
        user_text: str,
        language: str = "en",
        context: Optional[str] = None,
    ) -> tuple[str, Optional[dict]]:
        """
        Generate response, returning (text, tool_call_dict_or_None).
        """
        raw = self.generate(user_text, language, context)
        tool_call = self.extract_tool_call(raw)
        # Strip the JSON block from the visible response
        if tool_call:
            clean = re.sub(r'\{[^{}]*"tool"\s*:[^{}]*\}', "", raw, flags=re.DOTALL).strip()
            return clean, tool_call
        return raw, None


# Module-level singleton
_model_instance: Optional[GemmaModel] = None


def get_model() -> GemmaModel:
    global _model_instance
    if _model_instance is None:
        _model_instance = GemmaModel()
    return _model_instance
