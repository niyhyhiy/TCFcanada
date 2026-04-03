from __future__ import annotations

import os
from typing import Any, Optional, Union

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from .db import get_connection


load_dotenv()

app = FastAPI(title="TCF Canada API", version="0.1.0")

origins = [x.strip() for x in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000").split(",") if x.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/stats")
def stats() -> dict[str, list[dict[str, Any]]]:
    query = """
        SELECT
            proficiency_level,
            skill_category,
            skill_category_label,
            total_questions
        FROM view_learning_progress_summary
        ORDER BY proficiency_level, skill_category
    """
    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(query)
                rows = cur.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Failed to fetch stats: {exc}") from exc

    data = [
        {
            "proficiency_level": row[0],
            "skill_category": row[1],
            "skill_category_label": row[2],
            "total_questions": row[3],
        }
        for row in rows
    ]
    return {"items": data}


@app.get("/questions")
def questions(
    level: Optional[str] = Query(default=None),
    skill: Optional[str] = Query(default=None),
    limit: int = Query(default=12, ge=1, le=100),
    randomize: bool = Query(default=True),
) -> dict[str, list[dict[str, Any]]]:
    where_clauses: list[str] = []
    params: list[Any] = []

    if level:
        where_clauses.append("proficiency_level = %s")
        params.append(level.upper())
    if skill:
        where_clauses.append("skill_category = %s")
        params.append(skill.upper())

    where_sql = f"WHERE {' AND '.join(where_clauses)}" if where_clauses else ""
    order_sql = "ORDER BY random()" if randomize else "ORDER BY question_id DESC"

    query = f"""
        SELECT
            question_id,
            proficiency_level,
            skill_category,
            question_type,
            prompt,
            context_text,
            difficulty,
            is_active,
            general_explanation,
            test_taking_tip,
            detail_bundle
        FROM view_full_question_bundle
        {where_sql}
        {order_sql}
        LIMIT %s
    """
    params.append(limit)

    try:
        with get_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(query, params)
                rows = cur.fetchall()
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"Failed to fetch questions: {exc}") from exc

    data = [
        {
            "question_id": row[0],
            "proficiency_level": row[1],
            "skill_category": row[2],
            "question_type": row[3],
            "prompt": row[4],
            "context_text": row[5],
            "difficulty": row[6],
            "is_active": row[7],
            "general_explanation": row[8],
            "test_taking_tip": row[9],
            "detail_bundle": row[10],
        }
        for row in rows
    ]
    return {"items": data}
