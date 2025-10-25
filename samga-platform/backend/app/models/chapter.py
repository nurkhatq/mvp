from sqlalchemy import Column, String, Integer, Boolean, ForeignKey, JSON
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
from app.db.base import Base

class Chapter(Base):
    __tablename__ = "chapters"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    course_id = Column(UUID(as_uuid=True), ForeignKey("courses.id"), nullable=False)
    title = Column(String(500), nullable=False)
    order = Column(Integer, nullable=False)
    video_links = Column(JSON)  # List of YouTube URLs
    is_locked = Column(Boolean, default=True)
    
    course = relationship("Course", back_populates="chapters")
    tests = relationship("Test", back_populates="chapter")
