from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List
from uuid import UUID

from app.api.deps import get_db, get_admin_user
from app.models.user import User
from app.models.user_access import UserAccess
from app.models.course import Course
from app.schemas.user import UserInDB, UserUpdate

router = APIRouter()

@router.get("/users", response_model=List[UserInDB])
async def list_users(
    skip: int = 0,
    limit: int = 100,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    result = await db.execute(
        select(User).offset(skip).limit(limit)
    )
    return result.scalars().all()

@router.put("/users/{user_id}", response_model=UserInDB)
async def update_user(
    user_id: UUID,
    user_update: UserUpdate,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    update_data = user_update.dict(exclude_unset=True)
    for field, value in update_data.items():
        setattr(user, field, value)
    
    await db.commit()
    await db.refresh(user)
    return user

@router.post("/access/grant")
async def grant_access(
    user_id: UUID,
    course_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    """Предоставить доступ к курсу"""
    
    # Check if access already exists
    result = await db.execute(
        select(UserAccess).where(
            UserAccess.user_id == user_id,
            UserAccess.course_id == course_id
        )
    )
    existing = result.scalar_one_or_none()
    
    if existing:
        existing.has_access = True
        existing.granted_by = current_user.id
    else:
        access = UserAccess(
            user_id=user_id,
            course_id=course_id,
            has_access=True,
            granted_by=current_user.id
        )
        db.add(access)
    
    await db.commit()
    return {"message": "Access granted"}

@router.post("/access/revoke")
async def revoke_access(
    user_id: UUID,
    course_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    """Отозвать доступ к курсу"""
    
    result = await db.execute(
        select(UserAccess).where(
            UserAccess.user_id == user_id,
            UserAccess.course_id == course_id
        )
    )
    access = result.scalar_one_or_none()
    
    if access:
        access.has_access = False
        await db.commit()
    
    return {"message": "Access revoked"}
