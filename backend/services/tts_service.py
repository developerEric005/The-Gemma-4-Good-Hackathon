"""
EdgeClass AI — Coqui TTS Service (Offline Text-to-Speech)
Converts AI responses to speech audio (WAV bytes).
"""
import hashlib
import logging
import uuid
from pathlib import Path
from typing import Optional

from config import settings

logger = logging.getLogger(__name__)


class TTSService:
    """
    Offline TTS using Coqui TTS library.
    Falls back to pyttsx3 (system TTS) if Coqui is not available.
    """

    def __init__(self):
        self._tts_engine = None
        self._fallback_engine = None
        self._init_coqui()

    def _init_coqui(self):
        """Try to load Coqui TTS."""
        try:
            from TTS.api import TTS as CoquiTTS
            logger.info("Loading Coqui TTS model...")
            self._tts_engine = CoquiTTS(model_name=settings.TTS_EN_MODEL, progress_bar=False)
            logger.info("✅ Coqui TTS loaded.")
        except Exception as e:
            logger.warning(f"Coqui TTS not available ({e}), using pyttsx3 fallback.")
            self._init_pyttsx3()

    def _init_pyttsx3(self):
        """Fallback: system TTS."""
        try:
            import pyttsx3
            self._fallback_engine = pyttsx3.init()
            self._fallback_engine.setProperty("rate", 150)
            logger.info("✅ pyttsx3 TTS loaded as fallback.")
        except Exception as e:
            logger.error(f"Could not initialize any TTS engine: {e}")

    # ── Public API ────────────────────────────────────────────────────────────

    def synthesize(self, text: str, language: str = "en") -> Path:
        """
        Convert text to speech. Returns path to the WAV file.
        The file is saved in TTS_OUTPUT_DIR.
        """
        settings.TTS_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

        # Use hash of text+lang as filename to cache repeated phrases
        key = hashlib.md5(f"{language}:{text}".encode()).hexdigest()[:12]
        out_path = settings.TTS_OUTPUT_DIR / f"{key}.wav"

        if out_path.exists():
            return out_path   # Cache hit

        text = self._preprocess(text, language)

        if self._tts_engine is not None:
            try:
                return self._synthesize_coqui(text, out_path)
            except Exception as e:
                logger.warning(f"Coqui error, falling back: {e}")

        if self._fallback_engine is not None:
            return self._synthesize_pyttsx3(text, out_path)

        raise RuntimeError("No TTS engine available.")

    def synthesize_to_bytes(self, text: str, language: str = "en") -> bytes:
        """Return WAV bytes directly."""
        path = self.synthesize(text, language)
        return path.read_bytes()

    # ── Internal ──────────────────────────────────────────────────────────────

    def _preprocess(self, text: str, language: str) -> str:
        """Clean text for TTS (strip markdown, limit length, etc.)."""
        import re
        text = re.sub(r'#{1,6}\s*', '', text)           # remove markdown headings
        text = re.sub(r'\*{1,2}([^*]+)\*{1,2}', r'\1', text)  # bold/italic
        text = re.sub(r'`{1,3}[^`]*`{1,3}', '', text)  # inline code
        text = re.sub(r'\[([^\]]+)\]\([^\)]+\)', r'\1', text)  # links
        text = re.sub(r'\s+', ' ', text).strip()
        # Limit to ~500 chars for fast synthesis on low-end devices
        if len(text) > 800:
            text = text[:800] + "..."
        return text

    def _synthesize_coqui(self, text: str, out_path: Path) -> Path:
        self._tts_engine.tts_to_file(text=text, file_path=str(out_path))
        return out_path

    def _synthesize_pyttsx3(self, text: str, out_path: Path) -> Path:
        self._fallback_engine.save_to_file(text, str(out_path))
        self._fallback_engine.runAndWait()
        return out_path

    def is_available(self) -> bool:
        return self._tts_engine is not None or self._fallback_engine is not None


# ── Singleton ─────────────────────────────────────────────────────────────────

_tts_instance: Optional[TTSService] = None


def get_tts() -> TTSService:
    global _tts_instance
    if _tts_instance is None:
        _tts_instance = TTSService()
    return _tts_instance
