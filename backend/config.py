"""
EdgeClass AI — Backend Configuration
All tuneable parameters in one place.
"""
from pydantic_settings import BaseSettings
from pathlib import Path


class Settings(BaseSettings):
    # Server
    HOST: str = "0.0.0.0"
    PORT: int = 34130
    RELOAD: bool = True

    # Ollama / Gemma 4 
    OLLAMA_BASE_URL: str = "http://localhost:11434"
    GEMMA_MODEL: str = "gemma3:4b"          # change to gemma3:12b for better quality
    MAX_TOKENS: int = 1024
    TEMPERATURE: float = 0.7

    # RAG 
    DOCUMENTS_DIR: Path = Path("data/documents")
    FAISS_INDEX_PATH: Path = Path("data/faiss_index")
    EMBEDDING_MODEL: str = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"
    CHUNK_SIZE: int = 512
    CHUNK_OVERLAP: int = 64
    TOP_K_RESULTS: int = 3

    #  STT (Vosk)
    VOSK_EN_MODEL_PATH: Path = Path("models/vosk-model-small-en-us-0.15")
    VOSK_SW_MODEL_PATH: Path = Path("models/vosk-model-sw")
    SAMPLE_RATE: int = 16000

    #  TTS (Coqui) 
    TTS_EN_MODEL: str = "tts_models/en/ljspeech/tacotron2-DDC"
    TTS_SW_MODEL: str = "tts_models/en/ljspeech/tacotron2-DDC"   # fallback until SW model available
    TTS_OUTPUT_DIR: Path = Path("data/tts_output")

    #  Database 
    DATABASE_URL: str = "sqlite+aiosqlite:///./data/edgeclass.db"

    # Language 
    SUPPORTED_LANGUAGES: list = ["en", "sw"]
    DEFAULT_LANGUAGE: str = "en"

    #  Security / Sandbox
    CODE_EXEC_TIMEOUT: int = 5          # seconds to allow sandboxed code to run
    MAX_UPLOAD_SIZE_MB: int = 10

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


settings = Settings()

# Ensure required directories exist
for _dir in [
    settings.DOCUMENTS_DIR,
    settings.FAISS_INDEX_PATH.parent,
    settings.TTS_OUTPUT_DIR,
    Path("models"),
    Path("data"),
]:
    _dir.mkdir(parents=True, exist_ok=True)
