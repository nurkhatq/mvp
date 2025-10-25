from pydantic import BaseModel
from typing import Optional, List
from uuid import UUID
from app.models.course import CourseType

class CourseBase(BaseModel):
    code: str
    title: str
    course_type: CourseType
    major_code: Optional[str] = None
    price: int = 35000

class CourseCreate(CourseBase):
    pass

class CourseInDB(CourseBase):
    id: UUID
    is_active: bool
    
    class Config:
        from_attributes = True

class MajorBase(BaseModel):
    code: str
    title_kk: str
    title_ru: Optional[str] = None
    categories: List[str]

class MajorCreate(MajorBase):
    pass

class MajorInDB(MajorBase):
    id: UUID
    is_active: bool
    
    class Config:
        from_attributes = True
