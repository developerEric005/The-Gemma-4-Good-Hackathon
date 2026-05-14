"""
EdgeClass AI — CRUD Operations
Async database helpers for students, messages, quiz results, progress.
"""
import uuid
import aiosqlite
from datetime import datetime
from typing import List, Optional


# ── Students ──────────────────────────────────────────────────────────────────

async def upsert_student(db: aiosqlite.Connection, student_id: str, name: str = "Student", language: str = "en"):
    await db.execute(
        """INSERT OR IGNORE INTO students (id, name, language)
           VALUES (?, ?, ?)""",
        (student_id, name, language),
    )
    await db.commit()


# ── Sessions ──────────────────────────────────────────────────────────────────

async def create_session(db: aiosqlite.Connection, student_id: str) -> str:
    session_id = str(uuid.uuid4())
    await db.execute(
        "INSERT INTO sessions (id, student_id) VALUES (?, ?)",
        (session_id, student_id),
    )
    await db.commit()
    return session_id


async def close_session(db: aiosqlite.Connection, session_id: str):
    await db.execute(
        "UPDATE sessions SET ended_at=? WHERE id=?",
        (datetime.utcnow().isoformat(), session_id),
    )
    await db.commit()


# ── Messages ──────────────────────────────────────────────────────────────────

async def save_message(
    db: aiosqlite.Connection,
    session_id: str,
    student_id: str,
    role: str,
    content: str,
    language: str = "en",
    topic: Optional[str] = None,
):
    await db.execute(
        """INSERT INTO messages (session_id, student_id, role, content, language, topic)
           VALUES (?, ?, ?, ?, ?, ?)""",
        (session_id, student_id, role, content, language, topic),
    )
    await db.commit()


async def get_session_messages(db: aiosqlite.Connection, session_id: str) -> List[dict]:
    async with db.execute(
        "SELECT role, content FROM messages WHERE session_id=? ORDER BY created_at",
        (session_id,),
    ) as cursor:
        rows = await cursor.fetchall()
    return [{"role": r["role"], "content": r["content"]} for r in rows]


# ── Quiz Results ──────────────────────────────────────────────────────────────

async def save_quiz_result(
    db: aiosqlite.Connection,
    student_id: str,
    topic: str,
    score: int,
    total: int,
    language: str = "en",
):
    await db.execute(
        """INSERT INTO quiz_results (student_id, topic, score, total, language)
           VALUES (?, ?, ?, ?, ?)""",
        (student_id, topic, score, total, language),
    )
    await db.commit()


# ── Progress ──────────────────────────────────────────────────────────────────

async def get_all_students(db: aiosqlite.Connection) -> List[dict]:
    async with db.execute("SELECT * FROM students ORDER BY created_at DESC") as cur:
        rows = await cur.fetchall()
    return [dict(r) for r in rows]


async def get_student_progress(db: aiosqlite.Connection, student_id: str) -> dict:
    # Total sessions
    async with db.execute(
        "SELECT COUNT(*) as cnt FROM sessions WHERE student_id=?", (student_id,)
    ) as cur:
        total_sessions = (await cur.fetchone())["cnt"]

    # Quiz stats per topic
    async with db.execute(
        """SELECT topic,
                  COUNT(*) as sessions,
                  AVG(CAST(score AS FLOAT)/total*100) as avg_score,
                  MAX(created_at) as last_active
           FROM quiz_results
           WHERE student_id=?
           GROUP BY topic""",
        (student_id,),
    ) as cur:
        rows = await cur.fetchall()

    topics = [
        {
            "topic": r["topic"],
            "sessions": r["sessions"],
            "avg_score": round(r["avg_score"] or 0, 1),
            "last_active": r["last_active"] or "",
        }
        for r in rows
    ]

    weak_topics = [t["topic"] for t in topics if t["avg_score"] < 50]

    return {
        "student_id": student_id,
        "total_sessions": total_sessions,
        "topics": topics,
        "weak_topics": weak_topics,
    }


async def get_all_progress(db: aiosqlite.Connection) -> List[dict]:
    students = await get_all_students(db)
    results = []
    for s in students:
        progress = await get_student_progress(db, s["id"])
        results.append(progress)
    return results
