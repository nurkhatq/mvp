from sqlalchemy import Column, String, Integer, Boolean, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
import enum
from app.db.base import Base

class CourseType(str, enum.Enum):
    ENGLISH = "english"
    TGO = "tgo"
    PROFILE = "profile"

class Course(Base):
    __tablename__ = "courses"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    code = Column(String(50), unique=True, nullable=False, index=True)
    title = Column(String(500), nullable=False)
    course_type = Column(Enum(CourseType), nullable=False)
    major_code = Column(String(10), ForeignKey("majors.code"), nullable=True)
    price = Column(Integer, default=35000)
    is_active = Column(Boolean, default=True)
    
    chapters = relationship("Chapter", back_populates="course")
