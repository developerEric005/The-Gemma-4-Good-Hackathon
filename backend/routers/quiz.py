"""
EdgeClass AI — Quiz Router
POST /quiz         — generate MCQ quiz for a topic.
POST /quiz/result  — save a student quiz result.
"""
import json
import logging
import re
from fastapi import APIRouter, Depends

from models.schemas import QuizRequest, QuizResponse, QuizResultRequest, QuizQuestion, QuizOption, Language
from models.gemma_model import get_model
from database.db import get_db
from database import crud
import aiosqlite

router = APIRouter(prefix="/quiz", tags=["Quiz"])
logger = logging.getLogger(__name__)


QUIZ_PROMPT_EN = """Generate a multiple-choice quiz on the topic: "{topic}".

Create exactly {count} questions at {difficulty} difficulty level.

Return ONLY valid JSON in this exact format (no extra text):
{{
  "questions": [
    {{
      "question": "Question text here?",
      "options": [
        {{"label": "A", "text": "Option A"}},
        {{"label": "B", "text": "Option B"}},
        {{"label": "C", "text": "Option C"}},
        {{"label": "D", "text": "Option D"}}
      ],
      "correct_answer": "A",
      "explanation": "Brief explanation why A is correct."
    }}
  ]
}}"""

QUIZ_PROMPT_SW = """Tengeneza maswali ya chaguo nyingi kuhusu: "{topic}".

Unda maswali {count} ya ugumu wa {difficulty}.

Rudisha JSON tu katika muundo huu (bila maandishi mengine):
{{
  "maswali": [
    {{
      "swali": "Maandishi ya swali?",
      "chaguzi": [
        {{"lebo": "A", "maandishi": "Chaguo A"}},
        {{"lebo": "B", "maandishi": "Chaguo B"}},
        {{"lebo": "C", "maandishi": "Chaguo C"}},
        {{"lebo": "D", "maandishi": "Chaguo D"}}
      ],
      "jibu_sahihi": "A",
      "maelezo": "Maelezo mafupi."
    }}
  ]
}}"""


def parse_quiz_json(raw: str, language: str) -> list[QuizQuestion]:
    """Parse model output JSON into QuizQuestion objects."""
    # Strip markdown code fences if present
    raw = re.sub(r'```(?:json)?\s*', '', raw).strip().rstrip('`')

    try:
        data = json.loads(raw)
    except json.JSONDecodeError as e:
        logger.error(f"Quiz JSON parse error: {e}\nRaw: {raw[:300]}")
        return []

    questions = []

    # Handle both EN and SW JSON keys
    items = data.get("questions") or data.get("maswali") or []

    for item in items:
        q_text = item.get("question") or item.get("swali", "")
        opts_raw = item.get("options") or item.get("chaguzi") or []
        correct = item.get("correct_answer") or item.get("jibu_sahihi", "A")
        exp = item.get("explanation") or item.get("maelezo", "")

        options = []
        for o in opts_raw:
            label = o.get("label") or o.get("lebo", "")
            text = o.get("text") or o.get("maandishi", "")
            options.append(QuizOption(label=label, text=text))

        questions.append(QuizQuestion(
            question=q_text,
            options=options,
            correct_answer=correct,
            explanation=exp,
        ))

    return questions


@router.post("", response_model=QuizResponse)
async def generate_quiz(req: QuizRequest):
    """Generate an MCQ quiz for a given topic."""
    model = get_model()
    language = req.language.value

    if language == "sw":
        prompt = QUIZ_PROMPT_SW.format(
            topic=req.topic, count=req.count, difficulty=req.difficulty
        )
    else:
        prompt = QUIZ_PROMPT_EN.format(
            topic=req.topic, count=req.count, difficulty=req.difficulty
        )

    raw_response = model.generate(prompt, language=language)
    questions = parse_quiz_json(raw_response, language)

    # Fallback: if JSON parse failed, return 1 placeholder question
    if not questions:
        questions = [QuizQuestion(
            question=f"What is {req.topic}? (Quiz generation failed, please retry)",
            options=[
                QuizOption(label="A", text="Retry"),
                QuizOption(label="B", text="Skip"),
                QuizOption(label="C", text="Ask tutor"),
                QuizOption(label="D", text="None"),
            ],
            correct_answer="C",
            explanation="Quiz generation encountered an error. Try again.",
        )]

    return QuizResponse(
        topic=req.topic,
        questions=questions,
        language=Language(language),
    )


@router.post("/result")
async def submit_quiz_result(
    req: QuizResultRequest,
    db: aiosqlite.Connection = Depends(get_db),
):
    """Save a student's quiz result for progress tracking."""
    await crud.upsert_student(db, req.student_id, language=req.language.value)
    await crud.save_quiz_result(
        db,
        student_id=req.student_id,
        topic=req.topic,
        score=req.score,
        total=req.total,
        language=req.language.value,
    )
    return {"message": "Result saved", "percentage": round(req.score / req.total * 100, 1)}
