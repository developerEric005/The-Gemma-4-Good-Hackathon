"""
EdgeClass AI — Image Query Router
POST /image-query — extract text from image and answer the question.
"""
import logging
from fastapi import APIRouter, UploadFile, File, Form, Depends
from PIL import Image
import io

from models.schemas import ImageQueryResponse, Language
from models.gemma_model import get_model
from services.language_service import detect_language
from database.db import get_db
from database import crud
import aiosqlite

router = APIRouter(prefix="/image-query", tags=["Image Query"])
logger = logging.getLogger(__name__)


def extract_text_from_image(image_bytes: bytes) -> str:
    """OCR using pytesseract (must have Tesseract installed)."""
    try:
        import pytesseract
        img = Image.open(io.BytesIO(image_bytes))
        # Try English + Kiswahili OCR
        text = pytesseract.image_to_string(img, lang="eng+swa")
        return text.strip()
    except Exception as e:
        logger.warning(f"OCR failed: {e}. Tesseract may not be installed.")
        return ""


@router.post("", response_model=ImageQueryResponse)
async def image_query(
    image: UploadFile = File(...),
    language: str = Form(default="en"),
    student_id: str = Form(default="anonymous"),
    db: aiosqlite.Connection = Depends(get_db),
):
    """
    Receive an image, extract text via OCR, then answer the question with Gemma.
    Used for scanning handwritten notes, textbook pages, or exam questions.
    """
    image_bytes = await image.read()

    # Extract text from image
    extracted_text = extract_text_from_image(image_bytes)

    if not extracted_text:
        extracted_text = "[Image received — could not extract text via OCR. Please type the question.]"

    # Detect language
    detected_lang = detect_language(extracted_text) if extracted_text else language

    # Build prompt
    prompt = (
        f"The student has submitted an image containing the following text:\n\n"
        f"'{extracted_text}'\n\n"
        f"Please solve or explain this step-by-step."
    )

    model = get_model()
    response = model.generate(prompt, language=detected_lang)

    # Persist
    await crud.upsert_student(db, student_id, language=detected_lang)
    session_id = await crud.create_session(db, student_id)
    await crud.save_message(db, session_id, student_id, "user", f"[IMAGE] {extracted_text}", detected_lang)
    await crud.save_message(db, session_id, student_id, "assistant", response, detected_lang)

    return ImageQueryResponse(
        extracted_text=extracted_text,
        response=response,
        language=Language(detected_lang),
    )
