"""
EdgeClass AI — Language Detection Service
Detects English vs Kiswahili from text input.
"""
from langdetect import detect, LangDetectException
import re
import logging

logger = logging.getLogger(__name__)

# Common Kiswahili words for keyword-based fallback detection
KISWAHILI_KEYWORDS = {
    "ni", "na", "ya", "wa", "kwa", "la", "za", "pa", "ku", "mu",
    "nini", "vipi", "mbona", "kwa nini", "jinsi", "maelezo",
    "tafadhali", "asante", "karibu", "sawa", "ndiyo", "hapana",
    "eleza", "niambie", "saidia", "ninajua", "sijui", "naomba",
    "shule", "darasa", "mwalimu", "mwanafunzi", "jibu", "swali",
    "hesabu", "sayansi", "historia", "lugha", "jiografia",
}

KISWAHILI_THRESHOLD = 0.25  # fraction of words matching SW keywords


def detect_language(text: str) -> str:
    """
    Detect language of input text.
    Returns 'en' or 'sw'.
    Strategy:
      1. Try langdetect library
      2. Fall back to keyword-based detection for short texts
    """
    text = text.strip()
    if not text:
        return "en"

    # For very short text, use keyword heuristic
    if len(text.split()) <= 4:
        return _keyword_detect(text)

    try:
        lang = detect(text)
        # langdetect returns 'sw' for Swahili
        if lang in ("sw", "id"):   # Indonesian can be confused with SW
            # Confirm with keyword check
            if _keyword_detect(text) == "sw":
                return "sw"
        if lang == "sw":
            return "sw"
        return "en"
    except LangDetectException:
        return _keyword_detect(text)


def _keyword_detect(text: str) -> str:
    """Simple keyword-based Kiswahili detection."""
    words = re.findall(r'\b\w+\b', text.lower())
    if not words:
        return "en"
    sw_count = sum(1 for w in words if w in KISWAHILI_KEYWORDS)
    ratio = sw_count / len(words)
    return "sw" if ratio >= KISWAHILI_THRESHOLD else "en"


def ensure_language_tag(text: str, language: str) -> str:
    """
    Add language instruction prefix if needed for edge cases.
    """
    if language == "sw":
        return f"[JIBU KWA KISWAHILI]\n{text}"
    return text
