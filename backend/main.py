"""
EdgeClass AI — FastAPI Application Entry Point
"""
import logging
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import JSONResponse

from config import settings
from database.db import init_db
from models.gemma_model import get_model
from services.rag_service import get_rag
from services.stt_service import get_stt
from services.tts_service import get_tts

from routers import chat, voice, image_query, quiz, progress

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)


# ── Startup / Shutdown ────────────────────────────────────────────────────────

@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("🚀 EdgeClass AI starting up...")

    # Initialize database
    await init_db()

    # Warm up AI services (in background-friendly order)
    logger.info("Loading Gemma model via Ollama...")
    get_model()

    logger.info("Initializing RAG service...")
    rag = get_rag()
    if rag.total_chunks == 0:
        logger.info("No documents indexed yet. Add PDFs to data/documents/ and re-index.")
    else:
        logger.info(f"RAG ready with {rag.total_chunks} chunks.")

    logger.info("Initializing STT service...")
    get_stt()

    logger.info("Initializing TTS service...")
    get_tts()

    logger.info("✅ EdgeClass AI is ready.")
    yield

    logger.info("🛑 EdgeClass AI shutting down...")


# ── App Instance ──────────────────────────────────────────────────────────────

app = FastAPI(
    title="EdgeClass AI",
    description="Offline-first AI tutoring system powered by Gemma 4",
    version="1.0.0",
    lifespan=lifespan,
    docs_url="/docs",
    redoc_url="/redoc",
)

# CORS — allows Flutter app running on any local IP to connect
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Serve generated TTS audio files statically
TTS_DIR = settings.TTS_OUTPUT_DIR
TTS_DIR.mkdir(parents=True, exist_ok=True)
app.mount("/audio", StaticFiles(directory=str(TTS_DIR)), name="audio")

# ── Routers ───────────────────────────────────────────────────────────────────

app.include_router(chat.router)
app.include_router(voice.router)
app.include_router(image_query.router)
app.include_router(quiz.router)
app.include_router(progress.router)


# ── Utility Endpoints ─────────────────────────────────────────────────────────

@app.get("/", tags=["Health"])
async def root():
    return {
        "name": "EdgeClass AI",
        "version": "1.0.0",
        "status": "running",
        "model": settings.GEMMA_MODEL,
        "docs": "/docs",
    }


@app.get("/health", tags=["Health"])
async def health():
    rag = get_rag()
    stt = get_stt()
    tts = get_tts()
    return {
        "status": "ok",
        "rag_chunks": rag.total_chunks,
        "stt_en": stt.is_available("en"),
        "stt_sw": stt.is_available("sw"),
        "tts": tts.is_available(),
        "model": settings.GEMMA_MODEL,
    }


@app.post("/documents/index", tags=["Documents"])
async def index_documents():
    """Scan data/documents/ and index all PDFs/TXTs into FAISS."""
    rag = get_rag()
    count = rag.load_all_documents()
    return {"chunks_added": count, "total_chunks": rag.total_chunks}


# ── Dev Server Entry ──────────────────────────────────────────────────────────

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "main:app",
        host=settings.HOST,
        port=settings.PORT,
        reload=settings.RELOAD,
    )
