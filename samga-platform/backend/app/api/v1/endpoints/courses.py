from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from typing import List
from uuid import UUID

from app.api.deps import get_db, get_current_active_user, get_admin_user
from app.models.course import Course
from app.models.chapter import Chapter
from app.models.user_access import UserAccess
from app.schemas.course import CourseCreate, CourseInDB

router = APIRouter()

@router.get("/", response_model=List[CourseInDB])
async def list_courses(
    skip: int = 0,
    limit: int = 100,
    major_code: str = None,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    query = select(Course).where(Course.is_active == True)
    
    if major_code:
        query = query.where(Course.major_code == major_code)
    
    query = query.offset(skip).limit(limit)
    result = await db.execute(query)
    return result.scalars().all()

@router.get("/my", response_model=List[CourseInDB])
async def my_courses(
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    """Курсы к которым у пользователя есть доступ"""
    result = await db.execute(
        select(Course)
        .join(UserAccess)
        .where(UserAccess.user_id == current_user.id)
        .where(UserAccess.has_access == True)
    )
    return result.scalars().all()

@router.post("/", response_model=CourseInDB)
async def create_course(
    course_in: CourseCreate,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    course = Course(**course_in.dict())
    db.add(course)
    await db.commit()
    await db.refresh(course)
    return course

@router.get("/{course_id}", response_model=CourseInDB)
async def get_course(
    course_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    result = await db.execute(
        select(Course).where(Course.id == course_id)
    )
    course = result.scalar_one_or_none()
    
    if not course:
        raise HTTPException(status_code=404, detail="Course not found")
    
    return course
