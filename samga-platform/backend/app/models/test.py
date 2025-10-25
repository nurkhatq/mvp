from sqlalchemy import Column, String, Integer, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum
from app.db.base import Base

class TestType(str, enum.Enum):
    CHAPTER = "chapter"
    PRACTICE = "practice"
    EXAM = "exam"

class Test(Base):
    __tablename__ = "tests"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    chapter_id = Column(UUID(as_uuid=True), ForeignKey("chapters.id"), nullable=False)
    title = Column(String(500), nullable=False)
    test_type = Column(Enum(TestType), default=TestType.CHAPTER)
    time_limit_minutes = Column(Integer, default=30)
    passing_score = Column(Integer, default=70)
    
    chapter = relationship("Chapter", back_populates="tests")
    questions = relationship("Question", back_populates="test")
