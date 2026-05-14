"""
EdgeClass AI — Chat Router
POST /chat — plain text AI tutoring with RAG + function calling.
"""
import uuid
import logging
from fastapi import APIRouter, Depends
from fastapi.responses import JSONResponse

from models.schemas import ChatRequest, ChatResponse, Language
from models.gemma_model import get_model
from services.rag_service import get_rag
from services.function_calling import dispatch_tool
from services.language_service import detect_language
from database.db import get_db
from database import crud
import aiosqlite

router = APIRouter(prefix="/chat", tags=["Chat"])
logger = logging.getLogger(__name__)


@router.post("", response_model=ChatResponse)
async def chat(req: ChatRequest, db: aiosqlite.Connection = Depends(get_db)):
    # Auto-detect language if not explicitly sw
    language = req.language.value
    if language == "en":
        detected = detect_language(req.text)
        if detected == "sw":
            language = "sw"

    # Ensure student exists
    await crud.upsert_student(db, req.student_id, language=language)

    # Get or create session
    session_id = str(uuid.uuid4())
    session_id = await crud.create_session(db, req.student_id)

    # Retrieve RAG context
    context = ""
    sources = []
    if req.use_rag:
        rag = get_rag()
        context, sources = rag.get_context(req.text)

    # Run inference
    model = get_model()
    response_text, tool_call = model.generate_with_tools(
        req.text,
        language=language,
        context=context or None,
    )

    # Handle tool call if model requested one
    tool_used = None
    if tool_call:
        tool_name = tool_call.get("tool")
        tool_args = tool_call.get("args", {})
        tool_result = dispatch_tool(tool_name, tool_args)
        if tool_result:
            tool_used = tool_name
            # Append tool result to response
            tool_result_text = f"\n\n**Tool Result ({tool_name}):** {tool_result}"
            follow_up = model.generate(
                f"Tool result: {tool_result}\n\nUser question was: {req.text}\n\nNow give the full explanation.",
                language=language,
            )
            response_text = follow_up + tool_result_text

    # Persist messages
    await crud.save_message(db, session_id, req.student_id, "user", req.text, language)
    await crud.save_message(db, session_id, req.student_id, "assistant", response_text, language)

    return ChatResponse(
        response=response_text,
        language=Language(language),
        sources=sources,
        tool_used=tool_used,
        session_id=session_id,
    )
