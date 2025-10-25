from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_
from typing import List
from uuid import UUID
import redis.asyncio as aioredis
import json

from app.api.deps import get_db, get_current_active_user
from app.models.test import Test
from app.models.question import Question
from app.models.test_attempt import TestAttempt
from app.models.user_access import UserAccess
from app.schemas.test import TestWithQuestions, QuestionForStudent, TestAttemptCreate, TestAttemptResult
from app.core.config import settings

router = APIRouter()

# Redis connection
redis_client = None

async def get_redis():
    global redis_client
    if redis_client is None:
        redis_client = await aioredis.from_url(
            settings.REDIS_URL,
            encoding="utf-8",
            decode_responses=True
        )
    return redis_client

@router.get("/{test_id}", response_model=TestWithQuestions)
async def get_test(
    test_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    # Check cache first
    redis = await get_redis()
    cache_key = f"test:{test_id}"
    
    cached = await redis.get(cache_key)
    if cached:
        return json.loads(cached)
    
    # Get from DB
    result = await db.execute(
        select(Test).where(Test.id == test_id)
    )
    test = result.scalar_one_or_none()
    
    if not test:
        raise HTTPException(status_code=404, detail="Test not found")
    
    # Get questions
    result = await db.execute(
        select(Question)
        .where(Question.test_id == test_id)
        .order_by(Question.order)
    )
    questions = result.scalars().all()
    
    # Remove correct answers for students
    questions_for_student = []
    for q in questions:
        options_without_answers = [
            {"key": opt["key"], "text": opt["text"]}
            for opt in q.options
        ]
        questions_for_student.append(
            QuestionForStudent(
                id=q.id,
                question_text=q.question_text,
                question_type=q.question_type,
                options=options_without_answers,
                difficulty=q.difficulty,
                order=q.order
            )
        )
    
    test_data = TestWithQuestions(
        id=test.id,
        chapter_id=test.chapter_id,
        title=test.title,
        test_type=test.test_type,
        time_limit_minutes=test.time_limit_minutes,
        passing_score=test.passing_score,
        questions=questions_for_student
    )
    
    # Cache for 5 minutes
    await redis.setex(cache_key, 300, test_data.json())
    
    return test_data

@router.post("/{test_id}/submit", response_model=TestAttemptResult)
async def submit_test(
    test_id: UUID,
    attempt: TestAttemptCreate,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    # Get test and questions
    result = await db.execute(
        select(Test).where(Test.id == test_id)
    )
    test = result.scalar_one_or_none()
    
    if not test:
        raise HTTPException(status_code=404, detail="Test not found")
    
    result = await db.execute(
        select(Question).where(Question.test_id == test_id)
    )
    questions = result.scalars().all()
    
    # Calculate score
    correct_answers = 0
    total_questions = len(questions)
    
    for question in questions:
        question_id = str(question.id)
        user_answers = set(attempt.answers.get(question_id, []))
        
        correct_keys = set([
            opt["key"] for opt in question.options if opt["is_correct"]
        ])
        
        if user_answers == correct_keys:
            correct_answers += 1
    
    score = correct_answers
    max_score = total_questions
    percentage = (score / max_score * 100) if max_score > 0 else 0
    passed = percentage >= test.passing_score
    
    # Save attempt
    test_attempt = TestAttempt(
        user_id=current_user.id,
        test_id=test_id,
        answers=attempt.answers,
        score=score,
        max_score=max_score,
        time_spent_seconds=attempt.time_spent_seconds
    )
    db.add(test_attempt)
    await db.commit()
    await db.refresh(test_attempt)
    
    return TestAttemptResult(
        id=test_attempt.id,
        score=score,
        max_score=max_score,
        percentage=percentage,
        passed=passed,
        time_spent_seconds=attempt.time_spent_seconds,
        correct_answers=correct_answers,
        total_questions=total_questions
    )
