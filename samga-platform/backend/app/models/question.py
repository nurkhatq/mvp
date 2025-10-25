from sqlalchemy import Column, String, Integer, ForeignKey, JSON, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum
from app.db.base import Base

class QuestionType(str, enum.Enum):
    SINGLE = "single"
    MULTIPLE = "multiple"

class Question(Base):
    __tablename__ = "questions"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    test_id = Column(UUID(as_uuid=True), ForeignKey("tests.id"), nullable=False)
    question_text = Column(String(2000), nullable=False)
    question_type = Column(Enum(QuestionType), default=QuestionType.SINGLE)
    options = Column(JSON, nullable=False)  # [{"key": "A", "text": "...", "is_correct": bool}]
    difficulty = Column(String(1), default="A")  # A, B, C
    order = Column(Integer, nullable=False)
    
    test = relationship("Test", back_populates="questions")
