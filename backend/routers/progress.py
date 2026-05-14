"""
EdgeClass AI — Progress Router
GET /progress        — all students' progress.
GET /progress/{id}   — single student progress.
"""
from fastapi import APIRouter, Depends
from models.schemas import ProgressResponse
from database.db import get_db
from database import crud
import aiosqlite

router = APIRouter(prefix="/progress", tags=["Progress"])


@router.get("", response_model=ProgressResponse)
async def all_progress(db: aiosqlite.Connection = Depends(get_db)):
    """Return progress data for all students (Teacher Dashboard)."""
    data = await crud.get_all_progress(db)
    return ProgressResponse(students=data)


@router.get("/{student_id}")
async def student_progress(student_id: str, db: aiosqlite.Connection = Depends(get_db)):
    """Return progress data for a single student."""
    data = await crud.get_student_progress(db, student_id)
    return data
