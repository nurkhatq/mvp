from sqlalchemy import Column, String, JSON, Boolean
from sqlalchemy.dialects.postgresql import UUID
import uuid
from app.db.base import Base

class Major(Base):
    __tablename__ = "majors"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    code = Column(String(10), unique=True, nullable=False, index=True)
    title_kk = Column(String(500), nullable=False)
    title_ru = Column(String(500))
    categories = Column(JSON)
    is_active = Column(Boolean, default=True)
