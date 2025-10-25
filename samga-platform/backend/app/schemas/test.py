from pydantic import BaseModel
from typing import List, Dict, Any
from uuid import UUID
from app.models.test import TestType
from app.models.question import QuestionType

class QuestionOption(BaseModel):
    key: str
    text: str
    is_correct: bool

class QuestionBase(BaseModel):
    question_text: str
    question_type: QuestionType
    options: List[QuestionOption]
    difficulty: str = "A"
    order: int

class QuestionCreate(QuestionBase):
    test_id: UUID

class QuestionInDB(QuestionBase):
    id: UUID
    test_id: UUID
    
    class Config:
        from_attributes = True

class QuestionForStudent(BaseModel):
    """Вопрос без правильных ответов для студента"""
    id: UUID
    question_text: str
    question_type: QuestionType
    options: List[Dict[str, str]]  # Без is_correct
    difficulty: str
    order: int

class TestBase(BaseModel):
    title: str
    test_type: TestType
    time_limit_minutes: int = 30
    passing_score: int = 70

class TestCreate(TestBase):
    chapter_id: UUID

class TestInDB(TestBase):
    id: UUID
    chapter_id: UUID
    
    class Config:
        from_attributes = True

class TestWithQuestions(TestInDB):
    questions: List[QuestionForStudent]

class TestAttemptCreate(BaseModel):
    test_id: UUID
    answers: Dict[str, List[str]]  # {question_id: [selected_option_keys]}
    time_spent_seconds: int

class TestAttemptResult(BaseModel):
    id: UUID
    score: int
    max_score: int
    percentage: float
    passed: bool
    time_spent_seconds: int
    correct_answers: int
    total_questions: int
