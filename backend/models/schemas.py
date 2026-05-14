"""
EdgeClass AI — Pydantic Schemas
Request / Response models for all API endpoints.
"""
from pydantic import BaseModel, Field
from typing import Optional, List, Literal
from enum import Enum


class Language(str, Enum):
    en = "en"
    sw = "sw"


# ── Chat ──────────────────────────────────────────────────────────────────────

class ChatRequest(BaseModel):
    text: str = Field(..., min_length=1, max_length=4096, description="Student question")
    language: Language = Language.en
    student_id: Optional[str] = "anonymous"
    use_rag: bool = True

class ChatResponse(BaseModel):
    response: str
    language: Language
    sources: List[str] = []
    tool_used: Optional[str] = None
    session_id: Optional[str] = None


# ── Voice ─────────────────────────────────────────────────────────────────────

class VoiceChatRequest(BaseModel):
    transcribed_text: str
    language: Language = Language.en
    student_id: Optional[str] = "anonymous"

class VoiceChatResponse(BaseModel):
    response_text: str
    language: Language
    audio_url: str          # relative path to TTS-generated WAV
    sources: List[str] = []


# ── Image Query ───────────────────────────────────────────────────────────────

class ImageQueryResponse(BaseModel):
    extracted_text: str
    response: str
    language: Language


# ── Quiz ──────────────────────────────────────────────────────────────────────

class QuizRequest(BaseModel):
    topic: str
    count: int = Field(default=5, ge=1, le=20)
    language: Language = Language.en
    difficulty: Literal["easy", "medium", "hard"] = "medium"

class QuizOption(BaseModel):
    label: str          # A, B, C, D
    text: str

class QuizQuestion(BaseModel):
    question: str
    options: List[QuizOption]
    correct_answer: str  # label of correct option
    explanation: str

class QuizResponse(BaseModel):
    topic: str
    questions: List[QuizQuestion]
    language: Language


# ── Quiz Result ───────────────────────────────────────────────────────────────

class QuizResultRequest(BaseModel):
    student_id: str
    topic: str
    score: int
    total: int
    language: Language = Language.en


# ── Progress ──────────────────────────────────────────────────────────────────

class TopicStats(BaseModel):
    topic: str
    sessions: int
    avg_score: float
    last_active: str

class StudentProgress(BaseModel):
    student_id: str
    total_sessions: int
    topics: List[TopicStats]
    weak_topics: List[str]

class ProgressResponse(BaseModel):
    students: List[StudentProgress]


# ── RAG Documents ─────────────────────────────────────────────────────────────

class DocumentLoadRequest(BaseModel):
    filename: str

class DocumentLoadResponse(BaseModel):
    chunks_added: int
    message: str


# ── Function Call Schemas (for Gemma tool use) ────────────────────────────────

class CalculatorTool(BaseModel):
    expression: str = Field(..., description="Math expression to evaluate, e.g. '2 + 2 * 10'")

class RunCodeTool(BaseModel):
    code: str = Field(..., description="Python code to execute in a safe sandbox")
    language: str = "python"

class GenerateQuizTool(BaseModel):
    topic: str
    count: int = 5
