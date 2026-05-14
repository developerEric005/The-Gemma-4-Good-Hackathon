"""
EdgeClass AI — Vosk STT Service (Offline Speech-to-Text)
Supports English and Kiswahili via separate Vosk models.
"""
import io
import json
import logging
import wave
from pathlib import Path
from typing import Optional, Tuple

try:
    from vosk import Model, KaldiRecognizer, SetLogLevel
    SetLogLevel(-1)   # suppress Vosk verbose logs
    _VOSK_AVAILABLE = True
except ImportError:
    Model = KaldiRecognizer = SetLogLevel = None  # type: ignore
    _VOSK_AVAILABLE = False

from config import settings
logger = logging.getLogger(__name__)


class STTService:
    """Offline speech-to-text using Vosk."""

    def __init__(self):
        self._models: dict = {}
        self._load_models()

    def _load_models(self):
        if not _VOSK_AVAILABLE:
            logger.warning("Vosk library not installed — STT disabled. Run: pip install vosk")
            return
        for lang, path in [
            ("en", settings.VOSK_EN_MODEL_PATH),
            ("sw", settings.VOSK_SW_MODEL_PATH),
        ]:
            if path.exists():
                try:
                    self._models[lang] = Model(str(path))
                    logger.info(f"✅ Vosk model loaded for '{lang}' from {path}")
                except Exception as e:
                    logger.warning(f"Could not load Vosk model for '{lang}': {e}")
            else:
                logger.warning(
                    f"Vosk model path not found for '{lang}': {path}. "
                    f"Download from https://alphacephei.com/vosk/models"
                )

    def _get_model(self, language: str) -> Optional[Model]:
        """Return model for language, falling back to English."""
        return self._models.get(language) or self._models.get("en")

    def transcribe_wav_bytes(self, wav_bytes: bytes, language: str = "en") -> Tuple[str, float]:
        """
        Transcribe raw WAV audio bytes to text.
        Returns (transcribed_text, confidence).
        """
        model = self._get_model(language)
        if model is None:
            raise RuntimeError(
                "No Vosk model available. Please download a model first."
            )

        # Validate WAV
        try:
            with wave.open(io.BytesIO(wav_bytes)) as wf:
                if wf.getnchannels() != 1 or wf.getsampwidth() != 2:
                    raise ValueError("Audio must be MONO 16-bit WAV.")
                sample_rate = wf.getframerate()
                frames = wf.readframes(wf.getnframes())
        except Exception as e:
            raise ValueError(f"Invalid WAV file: {e}")

        rec = KaldiRecognizer(model, sample_rate)
        rec.SetWords(True)

        results = []
        chunk_size = 4000

        for i in range(0, len(frames), chunk_size):
            chunk = frames[i: i + chunk_size]
            if rec.AcceptWaveform(chunk):
                result = json.loads(rec.Result())
                if result.get("text"):
                    results.append(result)

        final = json.loads(rec.FinalResult())
        if final.get("text"):
            results.append(final)

        if not results:
            return "", 0.0

        full_text = " ".join(r["text"] for r in results).strip()

        # Compute average word confidence
        all_words = []
        for r in results:
            all_words.extend(r.get("result", []))
        if all_words:
            confidence = sum(w.get("conf", 1.0) for w in all_words) / len(all_words)
        else:
            confidence = 1.0

        return full_text, round(confidence, 3)

    def is_available(self, language: str = "en") -> bool:
        return self._get_model(language) is not None


# ── Singleton ─────────────────────────────────────────────────────────────────

_stt_instance: Optional[STTService] = None


def get_stt() -> STTService:
    global _stt_instance
    if _stt_instance is None:
        _stt_instance = STTService()
    return _stt_instance
