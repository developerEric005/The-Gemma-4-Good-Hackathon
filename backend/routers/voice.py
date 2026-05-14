"""
EdgeClass AI — Voice Router
POST /voice-chat — accept transcribed text, return response + TTS audio.
POST /transcribe  — accept raw WAV bytes, return transcription.
"""
import logging
import uuid
from pathlib import Path

from fastapi import APIRouter, UploadFile, File, Form, Depends
from fastapi.responses import FileResponse

from models.schemas import VoiceChatRequest, VoiceChatResponse, Language
from models.gemma_model import get_model
from services.rag_service import get_rag
from services.stt_service import get_stt
from services.tts_service import get_tts
from services.language_service import detect_language
from database.db import get_db
from database import crud
import aiosqlite

router = APIRouter(prefix="/voice", tags=["Voice"])
logger = logging.getLogger(__name__)


@router.post("/transcribe")
async def transcribe(
    audio: UploadFile = File(...),
    language: str = Form(default="en"),
):
    """
    Receive a WAV file and return the transcription.
    Flutter app sends raw WAV from microphone.
    """
    stt = get_stt()
    if not stt.is_available():
        return {"error": "STT model not available. Please install Vosk model.", "text": ""}

    wav_bytes = await audio.read()
    try:
        text, confidence = stt.transcribe_wav_bytes(wav_bytes, language)
    except Exception as e:
        logger.error(f"Transcription error: {e}")
        return {"error": str(e), "text": "", "confidence": 0}

    # Auto-detect if language wasn't firmly set
    if text and language == "en":
        detected = detect_language(text)
        language = detected

    return {
        "text": text,
        "language": language,
        "confidence": confidence,
    }


@router.post("/chat", response_model=VoiceChatResponse)
async def voice_chat(
    req: VoiceChatRequest,
    db: aiosqlite.Connection = Depends(get_db),
):
    """
    Receive transcribed text → generate AI response → synthesize to audio.
    Returns JSON with response_text + audio file URL.
    """
    language = req.language.value
    if language == "en":
        detected = detect_language(req.transcribed_text)
        if detected == "sw":
            language = "sw"

    await crud.upsert_student(db, req.student_id, language=language)
    session_id = await crud.create_session(db, req.student_id)

    # RAG retrieval
    rag = get_rag()
    context, sources = rag.get_context(req.transcribed_text)

    # Generate response
    model = get_model()
    response_text = model.generate(
        req.transcribed_text,
        language=language,
        context=context or None,
    )

    # TTS synthesis
    tts = get_tts()
    audio_url = ""
    try:
        audio_path = tts.synthesize(response_text, language)
        audio_url = f"/audio/{audio_path.name}"
    except Exception as e:
        logger.warning(f"TTS synthesis failed: {e}")

    # Persist
    await crud.save_message(db, session_id, req.student_id, "user", req.transcribed_text, language)
    await crud.save_message(db, session_id, req.student_id, "assistant", response_text, language)

    return VoiceChatResponse(
        response_text=response_text,
        language=Language(language),
        audio_url=audio_url,
        sources=sources,
    )


@router.post("/full-pipeline")
async def full_voice_pipeline(
    audio: UploadFile = File(...),
    language: str = Form(default="auto"),
    student_id: str = Form(default="anonymous"),
    db: aiosqlite.Connection = Depends(get_db),
):
    """
    All-in-one: WAV → STT → Gemma → TTS → return audio URL + text.
    This is the single endpoint the Flutter app hooks up for full duplex voice.
    """
    stt = get_stt()
    wav_bytes = await audio.read()

    # 1. Transcribe
    try:
        lang = language if language != "auto" else "en"
        text, confidence = stt.transcribe_wav_bytes(wav_bytes, lang)
    except Exception as e:
        return {"error": f"STT failed: {e}", "transcribed": "", "response": "", "audio_url": ""}

    if not text.strip():
        return {"error": "Could not understand audio", "transcribed": text, "response": "", "audio_url": ""}

    # 2. Language detection
    if language == "auto":
        lang = detect_language(text)

    # 3. RAG
    rag = get_rag()
    context, sources = rag.get_context(text)

    # 4. Generate
    model = get_model()
    response_text = model.generate(text, language=lang, context=context or None)

    # 5. TTS
    tts = get_tts()
    audio_url = ""
    try:
        audio_path = tts.synthesize(response_text, lang)
        audio_url = f"/audio/{audio_path.name}"
    except Exception as e:
        logger.warning(f"TTS failed: {e}")

    # 6. Persist
    await crud.upsert_student(db, student_id, language=lang)
    session_id = await crud.create_session(db, student_id)
    await crud.save_message(db, session_id, student_id, "user", text, lang)
    await crud.save_message(db, session_id, student_id, "assistant", response_text, lang)

    return {
        "transcribed": text,
        "transcription_confidence": confidence,
        "response": response_text,
        "language": lang,
        "sources": sources,
        "audio_url": audio_url,
    }
