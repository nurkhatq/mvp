from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List
from uuid import UUID

from app.api.deps import get_db, get_admin_user
from app.models.major import Major
from app.schemas.course import MajorCreate, MajorInDB

router = APIRouter()

@router.get("/", response_model=List[MajorInDB])
async def list_majors(
    skip: int = 0,
    limit: int = 100,
    db: AsyncSession = Depends(get_db)
):
    result = await db.execute(
        select(Major).where(Major.is_active == True).offset(skip).limit(limit)
    )
    return result.scalars().all()

@router.post("/", response_model=MajorInDB)
async def create_major(
    major_in: MajorCreate,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_admin_user)
):
    major = Major(**major_in.dict())
    db.add(major)
    await db.commit()
    await db.refresh(major)
    return major

@router.get("/{code}", response_model=MajorInDB)
async def get_major(
    code: str,
    db: AsyncSession = Depends(get_db)
):
    result = await db.execute(select(Major).where(Major.code == code))
    major = result.scalar_one_or_none()
    if not major:
        raise HTTPException(status_code=404, detail="Major not found")
    return major
