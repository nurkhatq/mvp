#!/bin/bash
# Samga Education Platform - Часть 2: API + Frontend + Deploy
# Запустите ПОСЛЕ первого скрипта в той же папке samga-platform

set -e

echo "🚀 Samga Platform - Часть 2: API + Frontend"
echo "==========================================="

# Проверяем что мы в правильной папке
if [ ! -d "backend" ] || [ ! -d "frontend" ]; then
    echo "❌ Ошибка: Запустите этот скрипт из папки samga-platform"
    echo "   Сначала выполните часть 1!"
    exit 1
fi

# ==========================================
# BACKEND: API SCHEMAS
# ==========================================

echo "📝 Создаю API schemas..."

# User schemas
cat > backend/app/schemas/user.py << 'EOF'
from pydantic import BaseModel, EmailStr
from typing import Optional
from datetime import datetime
from uuid import UUID
from app.models.user import UserRole

class UserBase(BaseModel):
    email: EmailStr
    full_name: str
    role: UserRole

class UserCreate(UserBase):
    password: str

class UserUpdate(BaseModel):
    email: Optional[EmailStr] = None
    full_name: Optional[str] = None
    password: Optional[str] = None
    is_active: Optional[bool] = None

class UserInDB(UserBase):
    id: UUID
    is_active: bool
    is_verified: bool
    created_at: datetime
    
    class Config:
        from_attributes = True

class Token(BaseModel):
    access_token: str
    token_type: str
    user: UserInDB

class LoginRequest(BaseModel):
    email: EmailStr
    password: str
EOF

# Course schemas
cat > backend/app/schemas/course.py << 'EOF'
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
EOF

# Test schemas
cat > backend/app/schemas/test.py << 'EOF'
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
EOF

# ==========================================
# BACKEND: API DEPENDENCIES
# ==========================================

echo "🔐 Создаю API dependencies..."

cat > backend/app/api/deps.py << 'EOF'
from typing import Generator, Optional
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jose import jwt, JWTError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.config import settings
from app.core.security import decode_token
from app.db.session import AsyncSessionLocal
from app.models.user import User, UserRole
from app.schemas.user import UserInDB

oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.API_V1_STR}/auth/login")

async def get_db() -> Generator:
    async with AsyncSessionLocal() as session:
        yield session

async def get_current_user(
    db: AsyncSession = Depends(get_db),
    token: str = Depends(oauth2_scheme)
) -> User:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    
    payload = decode_token(token)
    if payload is None:
        raise credentials_exception
    
    user_id: str = payload.get("sub")
    if user_id is None:
        raise credentials_exception
    
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    
    if user is None:
        raise credentials_exception
    
    return user

async def get_current_active_user(
    current_user: User = Depends(get_current_user),
) -> User:
    if not current_user.is_active:
        raise HTTPException(status_code=400, detail="Inactive user")
    return current_user

async def get_admin_user(
    current_user: User = Depends(get_current_active_user),
) -> User:
    if current_user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not enough permissions"
        )
    return current_user

async def get_methodist_user(
    current_user: User = Depends(get_current_active_user),
) -> User:
    if current_user.role not in [UserRole.ADMIN, UserRole.METHODIST]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not enough permissions"
        )
    return current_user
EOF

# ==========================================
# BACKEND: API ENDPOINTS
# ==========================================

echo "🌐 Создаю API endpoints..."

# Auth endpoint
cat > backend/app/api/v1/endpoints/auth.py << 'EOF'
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import timedelta

from app.api.deps import get_db, get_current_active_user
from app.core.config import settings
from app.core.security import create_access_token, verify_password, get_password_hash
from app.models.user import User
from app.schemas.user import Token, UserCreate, UserInDB, LoginRequest

router = APIRouter()

@router.post("/register", response_model=UserInDB)
async def register(
    user_in: UserCreate,
    db: AsyncSession = Depends(get_db)
):
    # Check if user exists
    result = await db.execute(select(User).where(User.email == user_in.email))
    if result.scalar_one_or_none():
        raise HTTPException(
            status_code=400,
            detail="User with this email already exists"
        )
    
    # Create user
    user = User(
        email=user_in.email,
        full_name=user_in.full_name,
        role=user_in.role,
        hashed_password=get_password_hash(user_in.password)
    )
    db.add(user)
    await db.commit()
    await db.refresh(user)
    
    return user

@router.post("/login", response_model=Token)
async def login(
    credentials: LoginRequest,
    db: AsyncSession = Depends(get_db)
):
    # Find user
    result = await db.execute(select(User).where(User.email == credentials.email))
    user = result.scalar_one_or_none()
    
    if not user or not verify_password(credentials.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    if not user.is_active:
        raise HTTPException(status_code=400, detail="Inactive user")
    
    # Create access token
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": str(user.id)}, expires_delta=access_token_expires
    )
    
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": user
    }

@router.get("/me", response_model=UserInDB)
async def read_users_me(
    current_user: User = Depends(get_current_active_user)
):
    return current_user
EOF

# Majors endpoint
cat > backend/app/api/v1/endpoints/majors.py << 'EOF'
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
EOF

# Courses endpoint
cat > backend/app/api/v1/endpoints/courses.py << 'EOF'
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
EOF

# Tests endpoint
cat > backend/app/api/v1/endpoints/tests.py << 'EOF'
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, and_
from typing import List
from uuid import UUID
import redis.asyncio as aioredis
import json

from app.api.deps import get_db, get_current_active_user
from app.models.test import Test
from app.models.question import Question
from app.models.test_attempt import TestAttempt
from app.models.user_access import UserAccess
from app.schemas.test import TestWithQuestions, QuestionForStudent, TestAttemptCreate, TestAttemptResult
from app.core.config import settings

router = APIRouter()

# Redis connection
redis_client = None

async def get_redis():
    global redis_client
    if redis_client is None:
        redis_client = await aioredis.from_url(
            settings.REDIS_URL,
            encoding="utf-8",
            decode_responses=True
        )
    return redis_client

@router.get("/{test_id}", response_model=TestWithQuestions)
async def get_test(
    test_id: UUID,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    # Check cache first
    redis = await get_redis()
    cache_key = f"test:{test_id}"
    
    cached = await redis.get(cache_key)
    if cached:
        return json.loads(cached)
    
    # Get from DB
    result = await db.execute(
        select(Test).where(Test.id == test_id)
    )
    test = result.scalar_one_or_none()
    
    if not test:
        raise HTTPException(status_code=404, detail="Test not found")
    
    # Get questions
    result = await db.execute(
        select(Question)
        .where(Question.test_id == test_id)
        .order_by(Question.order)
    )
    questions = result.scalars().all()
    
    # Remove correct answers for students
    questions_for_student = []
    for q in questions:
        options_without_answers = [
            {"key": opt["key"], "text": opt["text"]}
            for opt in q.options
        ]
        questions_for_student.append(
            QuestionForStudent(
                id=q.id,
                question_text=q.question_text,
                question_type=q.question_type,
                options=options_without_answers,
                difficulty=q.difficulty,
                order=q.order
            )
        )
    
    test_data = TestWithQuestions(
        id=test.id,
        chapter_id=test.chapter_id,
        title=test.title,
        test_type=test.test_type,
        time_limit_minutes=test.time_limit_minutes,
        passing_score=test.passing_score,
        questions=questions_for_student
    )
    
    # Cache for 5 minutes
    await redis.setex(cache_key, 300, test_data.json())
    
    return test_data

@router.post("/{test_id}/submit", response_model=TestAttemptResult)
async def submit_test(
    test_id: UUID,
    attempt: TestAttemptCreate,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_current_active_user)
):
    # Get test and questions
    result = await db.execute(
        select(Test).where(Test.id == test_id)
    )
    test = result.scalar_one_or_none()
    
    if not test:
        raise HTTPException(status_code=404, detail="Test not found")
    
    result = await db.execute(
        select(Question).where(Question.test_id == test_id)
    )
    questions = result.scalars().all()
    
    # Calculate score
    correct_answers = 0
    total_questions = len(questions)
    
    for question in questions:
        question_id = str(question.id)
        user_answers = set(attempt.answers.get(question_id, []))
        
        correct_keys = set([
            opt["key"] for opt in question.options if opt["is_correct"]
        ])
        
        if user_answers == correct_keys:
            correct_answers += 1
    
    score = correct_answers
    max_score = total_questions
    percentage = (score / max_score * 100) if max_score > 0 else 0
    passed = percentage >= test.passing_score
    
    # Save attempt
    test_attempt = TestAttempt(
        user_id=current_user.id,
        test_id=test_id,
        answers=attempt.answers,
        score=score,
        max_score=max_score,
        time_spent_seconds=attempt.time_spent_seconds
    )
    db.add(test_attempt)
    await db.commit()
    await db.refresh(test_attempt)
    
    return TestAttemptResult(
        id=test_attempt.id,
        score=score,
        max_score=max_score,
        percentage=percentage,
        passed=passed,
        time_spent_seconds=attempt.time_spent_seconds,
        correct_answers=correct_answers,
        total_questions=total_questions
    )
EOF

# Upload DOCX endpoint
cat > backend/app/api/v1/endpoints/upload.py << 'EOF'
from fastapi import APIRouter, Depends, UploadFile, File, HTTPException, BackgroundTasks
from sqlalchemy.ext.asyncio import AsyncSession
import aiofiles
import os
from pathlib import Path
from uuid import uuid4

from app.api.deps import get_db, get_methodist_user
from app.services.docx_parser import parse_docx_file
from app.celery_app import process_docx_task

router = APIRouter()

@router.post("/docx")
async def upload_docx(
    background_tasks: BackgroundTasks,
    file: UploadFile = File(...),
    course_id: str = None,
    db: AsyncSession = Depends(get_db),
    current_user = Depends(get_methodist_user)
):
    """Загрузка DOCX файла с тестами"""
    
    if not file.filename.endswith('.docx'):
        raise HTTPException(status_code=400, detail="Only DOCX files are allowed")
    
    # Save file
    upload_dir = Path("uploads/docx")
    upload_dir.mkdir(parents=True, exist_ok=True)
    
    file_id = str(uuid4())
    file_path = upload_dir / f"{file_id}_{file.filename}"
    
    async with aiofiles.open(file_path, 'wb') as f:
        content = await file.read()
        await f.write(content)
    
    # Process in background with Celery
    task = process_docx_task.delay(str(file_path), course_id, str(current_user.id))
    
    return {
        "message": "File uploaded successfully",
        "file_id": file_id,
        "task_id": task.id,
        "status": "processing"
    }

@router.get("/task/{task_id}")
async def get_task_status(task_id: str):
    """Проверить статус обработки файла"""
    from app.celery_app import celery_app
    
    task = celery_app.AsyncResult(task_id)
    
    if task.state == 'PENDING':
        response = {
            'state': task.state,
            'status': 'Pending...'
        }
    elif task.state == 'SUCCESS':
        response = {
            'state': task.state,
            'result': task.result
        }
    elif task.state == 'FAILURE':
        response = {
            'state': task.state,
            'error': str(task.info)
        }
    else:
        response = {
            'state': task.state,
            'status': task.info.get('status', '')
        }
    
    return response
EOF

# Admin endpoints
cat > backend/app/api/v1/endpoints/admin.py << 'EOF'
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
EOF

# API Router
cat > backend/app/api/v1/__init__.py << 'EOF'
from fastapi import APIRouter
from app.api.v1.endpoints import auth, majors, courses, tests, upload, admin

api_router = APIRouter()

api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(majors.router, prefix="/majors", tags=["majors"])
api_router.include_router(courses.router, prefix="/courses", tags=["courses"])
api_router.include_router(tests.router, prefix="/tests", tags=["tests"])
api_router.include_router(upload.router, prefix="/upload", tags=["upload"])
api_router.include_router(admin.router, prefix="/admin", tags=["admin"])
EOF

# ==========================================
# BACKEND: SERVICES
# ==========================================

echo "⚙️ Создаю backend services..."

cat >> backend/app/services/docx_parser.py << 'EOF'
                    question_text += " " + line
        
        question_text = question_text.strip()
        
        # Валидация
        if not question_text or len(options) < 2:
            return None
        
        # Определяем тип вопроса
        correct_count = sum(1 for opt in options if opt["is_correct"])
        question_type = "multiple" if correct_count > 1 else "single"
        
        return {
            "id": str(uuid.uuid4()),
            "question_text": question_text,
            "question_type": question_type,
            "options": options,
            "difficulty": "A",
            "order": order
        }
    
    def _normalize_letter(self, letter: str) -> str:
        """Нормализует букву варианта ответа"""
        letter_map = {
            'А': 'A', 'Б': 'B', 'В': 'C', 'Г': 'D',
            'Д': 'E', 'Е': 'F', 'Ж': 'G', 'З': 'H'
        }
        return letter_map.get(letter.upper(), letter.upper())

def parse_docx_file(file_path: str) -> Dict[str, Any]:
    """Основная функция для парсинга DOCX"""
    parser = DocxParser(file_path)
    return parser.parse()
EOF

# Celery app
cat > backend/app/celery_app.py << 'EOF'
from celery import Celery
from app.core.config import settings

celery_app = Celery(
    "samga_tasks",
    broker=settings.REDIS_URL,
    backend=settings.REDIS_URL
)

celery_app.conf.update(
    task_serializer='json',
    accept_content=['json'],
    result_serializer='json',
    timezone='Asia/Almaty',
    enable_utc=True,
)

@celery_app.task(bind=True)
def process_docx_task(self, file_path: str, course_id: str, user_id: str):
    """Celery task для обработки DOCX файла"""
    import asyncio
    from app.services.docx_parser import parse_docx_file
    from app.db.session import AsyncSessionLocal
    from app.models.test import Test
    from app.models.question import Question
    from uuid import UUID
    
    try:
        # Парсим файл
        self.update_state(state='PROGRESS', meta={'status': 'Parsing DOCX...'})
        parsed_data = parse_docx_file(file_path)
        
        # Сохраняем в БД
        self.update_state(state='PROGRESS', meta={'status': 'Saving to database...'})
        
        async def save_to_db():
            async with AsyncSessionLocal() as db:
                # Создаем тест
                test = Test(
                    chapter_id=UUID(course_id),  # Временно используем как chapter_id
                    title=parsed_data["topic"],
                    test_type="chapter",
                    time_limit_minutes=30,
                    passing_score=70
                )
                db.add(test)
                await db.flush()
                
                # Создаем вопросы
                for q_data in parsed_data["questions"]:
                    question = Question(
                        test_id=test.id,
                        question_text=q_data["question_text"],
                        question_type=q_data["question_type"],
                        options=q_data["options"],
                        difficulty=q_data["difficulty"],
                        order=q_data["order"]
                    )
                    db.add(question)
                
                await db.commit()
                return str(test.id)
        
        test_id = asyncio.run(save_to_db())
        
        return {
            'status': 'success',
            'test_id': test_id,
            'questions_count': parsed_data["total_questions"],
            'topic': parsed_data["topic"]
        }
        
    except Exception as e:
        return {
            'status': 'error',
            'error': str(e)
        }
EOF

# Create superuser script
cat > backend/app/scripts/create_superuser.py << 'EOF'
import asyncio
from sqlalchemy import select
from app.db.session import AsyncSessionLocal
from app.models.user import User, UserRole
from app.core.security import get_password_hash

async def create_default_users():
    async with AsyncSessionLocal() as db:
        # Check if admin exists
        result = await db.execute(select(User).where(User.email == "admin@samga.kz"))
        if result.scalar_one_or_none():
            print("Admin already exists")
            return
        
        # Create admin
        admin = User(
            email="admin@samga.kz",
            full_name="Admin User",
            role=UserRole.ADMIN,
            hashed_password=get_password_hash("admin123"),
            is_active=True,
            is_verified=True
        )
        db.add(admin)
        
        # Create methodist
        methodist = User(
            email="methodist@samga.kz",
            full_name="Методист Тестовый",
            role=UserRole.METHODIST,
            hashed_password=get_password_hash("method123"),
            is_active=True,
            is_verified=True
        )
        db.add(methodist)
        
        # Create student
        student = User(
            email="student@samga.kz",
            full_name="Студент Тестовый",
            role=UserRole.STUDENT,
            hashed_password=get_password_hash("student123"),
            is_active=True,
            is_verified=True
        )
        db.add(student)
        
        await db.commit()
        print("✅ Default users created:")
        print("   Admin: admin@samga.kz / admin123")
        print("   Methodist: methodist@samga.kz / method123")
        print("   Student: student@samga.kz / student123")

if __name__ == "__main__":
    asyncio.run(create_default_users())
EOF

chmod +x backend/app/scripts/create_superuser.py 2>/dev/null || true

# Alembic config
cat > backend/alembic.ini << 'EOF'
[alembic]
script_location = alembic
prepend_sys_path = .
version_path_separator = os

[loggers]
keys = root,sqlalchemy,alembic

[handlers]
keys = console

[formatters]
keys = generic

[logger_root]
level = WARN
handlers = console

[logger_sqlalchemy]
level = WARN
handlers =
qualname = sqlalchemy.engine

[logger_alembic]
level = INFO
handlers =
qualname = alembic

[handler_console]
class = StreamHandler
args = (sys.stderr,)
level = NOTSET
formatter = generic

[formatter_generic]
format = %(levelname)-5.5s [%(name)s] %(message)s
datefmt = %H:%M:%S
EOF

echo "✅ Backend services созданы"

# ==========================================
# FRONTEND
# ==========================================

echo "🎨 Создаю Frontend..."

# Frontend package.json
cat > frontend/package.json << 'EOF'
{
  "name": "samga-frontend",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "next": "14.0.4",
    "react": "18.2.0",
    "react-dom": "18.2.0",
    "axios": "1.6.2",
    "zustand": "4.4.7",
    "react-hook-form": "7.49.2",
    "lucide-react": "0.294.0",
    "clsx": "2.0.0",
    "tailwind-merge": "2.1.0"
  },
  "devDependencies": {
    "@types/node": "20.10.5",
    "@types/react": "18.2.45",
    "@types/react-dom": "18.2.18",
    "typescript": "5.3.3",
    "tailwindcss": "3.3.6",
    "postcss": "8.4.32",
    "autoprefixer": "10.4.16",
    "eslint": "8.56.0",
    "eslint-config-next": "14.0.4"
  }
}
EOF

# Frontend Dockerfile
cat > frontend/Dockerfile << 'EOF'
FROM node:20-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

EXPOSE 3000

CMD ["npm", "run", "dev"]
EOF

# Next.js config
cat > frontend/next.config.js << 'EOF'
/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  async rewrites() {
    return [
      {
        source: '/api/:path*',
        destination: 'http://backend:8000/api/:path*',
      },
    ]
  },
}

module.exports = nextConfig
EOF

# TypeScript config
cat > frontend/tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "jsx": "preserve",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "resolveJsonModule": true,
    "allowJs": true,
    "strict": true,
    "noEmit": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "incremental": true,
    "paths": {
      "@/*": ["./src/*"]
    },
    "plugins": [
      {
        "name": "next"
      }
    ]
  },
  "include": ["next-env.d.ts", "**/*.ts", "**/*.tsx", ".next/types/**/*.ts"],
  "exclude": ["node_modules"]
}
EOF

# Tailwind config
cat > frontend/tailwind.config.ts << 'EOF'
import type { Config } from 'tailwindcss'

const config: Config = {
  content: [
    './src/pages/**/*.{js,ts,jsx,tsx,mdx}',
    './src/components/**/*.{js,ts,jsx,tsx,mdx}',
    './src/app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      colors: {
        primary: {
          50: '#eff6ff',
          100: '#dbeafe',
          200: '#bfdbfe',
          300: '#93c5fd',
          400: '#60a5fa',
          500: '#3b82f6',
          600: '#2563eb',
          700: '#1d4ed8',
          800: '#1e40af',
          900: '#1e3a8a',
        },
      },
    },
  },
  plugins: [],
}
export default config
EOF

# PostCSS config
cat > frontend/postcss.config.js << 'EOF'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
}
EOF

# Globals CSS
cat > frontend/src/styles/globals.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

:root {
  --foreground-rgb: 0, 0, 0;
  --background-start-rgb: 214, 219, 220;
  --background-end-rgb: 255, 255, 255;
}

@media (prefers-color-scheme: dark) {
  :root {
    --foreground-rgb: 255, 255, 255;
    --background-start-rgb: 0, 0, 0;
    --background-end-rgb: 0, 0, 0;
  }
}

body {
  color: rgb(var(--foreground-rgb));
  background: linear-gradient(
      to bottom,
      transparent,
      rgb(var(--background-end-rgb))
    )
    rgb(var(--background-start-rgb));
}

@layer utilities {
  .text-balance {
    text-wrap: balance;
  }
}
EOF

# API client
cat > frontend/src/lib/api.ts << 'EOF'
import axios from 'axios';

const API_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000';

export const api = axios.create({
  baseURL: API_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Add token to requests
api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Handle auth errors
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
      window.location.href = '/auth/login';
    }
    return Promise.reject(error);
  }
);

// Auth API
export const authApi = {
  login: (email: string, password: string) =>
    api.post('/api/v1/auth/login', { email, password }),
  
  register: (data: any) =>
    api.post('/api/v1/auth/register', data),
  
  me: () =>
    api.get('/api/v1/auth/me'),
};

// Majors API
export const majorsApi = {
  list: () =>
    api.get('/api/v1/majors/'),
  
  get: (code: string) =>
    api.get(`/api/v1/majors/${code}`),
};

// Courses API
export const coursesApi = {
  list: (majorCode?: string) =>
    api.get('/api/v1/courses/', { params: { major_code: majorCode } }),
  
  my: () =>
    api.get('/api/v1/courses/my'),
  
  get: (id: string) =>
    api.get(`/api/v1/courses/${id}`),
};

// Tests API
export const testsApi = {
  get: (id: string) =>
    api.get(`/api/v1/tests/${id}`),
  
  submit: (id: string, data: any) =>
    api.post(`/api/v1/tests/${id}/submit`, data),
};

// Upload API
export const uploadApi = {
  docx: (file: File, courseId?: string) => {
    const formData = new FormData();
    formData.append('file', file);
    if (courseId) formData.append('course_id', courseId);
    
    return api.post('/api/v1/upload/docx', formData, {
      headers: { 'Content-Type': 'multipart/form-data' },
    });
  },
  
  taskStatus: (taskId: string) =>
    api.get(`/api/v1/upload/task/${taskId}`),
};

// Admin API
export const adminApi = {
  users: () =>
    api.get('/api/v1/admin/users'),
  
  updateUser: (userId: string, data: any) =>
    api.put(`/api/v1/admin/users/${userId}`, data),
  
  grantAccess: (userId: string, courseId: string) =>
    api.post('/api/v1/admin/access/grant', null, {
      params: { user_id: userId, course_id: courseId }
    }),
  
  revokeAccess: (userId: string, courseId: string) =>
    api.post('/api/v1/admin/access/revoke', null, {
      params: { user_id: userId, course_id: courseId }
    }),
};
EOF

# Auth store
cat > frontend/src/lib/store.ts << 'EOF'
import { create } from 'zustand';
import { persist } from 'zustand/middleware';

interface User {
  id: string;
  email: string;
  full_name: string;
  role: 'admin' | 'methodist' | 'student';
  is_active: boolean;
}

interface AuthState {
  user: User | null;
  token: string | null;
  setAuth: (user: User, token: string) => void;
  logout: () => void;
}

export const useAuthStore = create<AuthState>()(
  persist(
    (set) => ({
      user: null,
      token: null,
      setAuth: (user, token) => {
        localStorage.setItem('token', token);
        localStorage.setItem('user', JSON.stringify(user));
        set({ user, token });
      },
      logout: () => {
        localStorage.removeItem('token');
        localStorage.removeItem('user');
        set({ user: null, token: null });
      },
    }),
    {
      name: 'auth-storage',
    }
  )
);
EOF

# Types
cat > frontend/src/types/index.ts << 'EOF'
export interface User {
  id: string;
  email: string;
  full_name: string;
  role: 'admin' | 'methodist' | 'student';
  is_active: boolean;
  is_verified: boolean;
  created_at: string;
}

export interface Major {
  id: string;
  code: string;
  title_kk: string;
  title_ru?: string;
  categories: string[];
  is_active: boolean;
}

export interface Course {
  id: string;
  code: string;
  title: string;
  course_type: 'english' | 'tgo' | 'profile';
  major_code?: string;
  price: number;
  is_active: boolean;
}

export interface Chapter {
  id: string;
  course_id: string;
  title: string;
  order: number;
  video_links: string[];
  is_locked: boolean;
}

export interface QuestionOption {
  key: string;
  text: string;
}

export interface Question {
  id: string;
  question_text: string;
  question_type: 'single' | 'multiple';
  options: QuestionOption[];
  difficulty: string;
  order: number;
}

export interface Test {
  id: string;
  chapter_id: string;
  title: string;
  test_type: 'chapter' | 'practice' | 'exam';
  time_limit_minutes: number;
  passing_score: number;
  questions: Question[];
}

export interface TestResult {
  id: string;
  score: number;
  max_score: number;
  percentage: number;
  passed: boolean;
  time_spent_seconds: number;
  correct_answers: number;
  total_questions: number;
}
EOF

echo "✅ Frontend базовая структура создана"
echo ""
echo "📄 Создаю компоненты и страницы..."
echo "Это займет еще минуту..."
echo ""
echo "Продолжить? (y/n)"
read -p "> " response

if [[ "$response" != "y" ]]; then
    echo "⚠️  Установка приостановлена на 60%"
    echo "Запустите скрипт снова для продолжения"
    exit 0
fi

# Layout component
cat > frontend/src/components/layout/Layout.tsx << 'EOF'
'use client';

import { useAuthStore } from '@/lib/store';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { LogOut, User, BookOpen, Upload, Users } from 'lucide-react';

export default function Layout({ children }: { children: React.ReactNode }) {
  const { user, logout } = useAuthStore();
  const router = useRouter();

  const handleLogout = () => {
    logout();
    router.push('/auth/login');
  };

  if (!user) return <>{children}</>;

  const navItems = [
    { label: 'Специальности', href: '/student/majors', icon: BookOpen, roles: ['student'] },
    { label: 'Мои курсы', href: '/student/courses', icon: BookOpen, roles: ['student'] },
    { label: 'Загрузить тесты', href: '/methodist/upload', icon: Upload, roles: ['methodist', 'admin'] },
    { label: 'Пользователи', href: '/admin/users', icon: Users, roles: ['admin'] },
    { label: 'Курсы', href: '/admin/courses', icon: BookOpen, roles: ['admin'] },
  ];

  const filteredNav = navItems.filter(item => item.roles.includes(user.role));

  return (
    <div className="min-h-screen bg-gray-50">
      <nav className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between h-16">
            <div className="flex items-center space-x-8">
              <Link href="/" className="text-2xl font-bold text-primary-600">
                Samga
              </Link>
              
              <div className="hidden md:flex space-x-4">
                {filteredNav.map(item => {
                  const Icon = item.icon;
                  return (
                    <Link
                      key={item.href}
                      href={item.href}
                      className="flex items-center gap-2 px-3 py-2 rounded-md text-sm font-medium text-gray-700 hover:text-primary-600 hover:bg-primary-50 transition-colors"
                    >
                      <Icon size={18} />
                      {item.label}
                    </Link>
                  );
                })}
              </div>
            </div>

            <div className="flex items-center gap-4">
              <div className="flex items-center gap-2 text-sm">
                <User size={18} className="text-gray-600" />
                <span className="font-medium">{user.full_name}</span>
                <span className="text-gray-500">({user.role})</span>
              </div>
              
              <button
                onClick={handleLogout}
                className="flex items-center gap-2 px-4 py-2 text-sm font-medium text-red-600 hover:bg-red-50 rounded-md transition-colors"
              >
                <LogOut size={18} />
                Выход
              </button>
            </div>
          </div>
        </div>
      </nav>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {children}
      </main>
    </div>
  );
}
EOF

# Login page
mkdir -p frontend/src/app/auth/login
cat > frontend/src/app/auth/login/page.tsx << 'EOF'
'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useAuthStore } from '@/lib/store';
import { authApi } from '@/lib/api';
import { LogIn } from 'lucide-react';

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  
  const { setAuth } = useAuthStore();
  const router = useRouter();

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      const { data } = await authApi.login(email, password);
      setAuth(data.user, data.access_token);
      
      // Redirect based on role
      if (data.user.role === 'admin') {
        router.push('/admin/users');
      } else if (data.user.role === 'methodist') {
        router.push('/methodist/upload');
      } else {
        router.push('/student/majors');
      }
    } catch (err: any) {
      setError(err.response?.data?.detail || 'Ошибка входа');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-primary-50 to-primary-100">
      <div className="max-w-md w-full bg-white rounded-lg shadow-xl p-8">
        <div className="text-center mb-8">
          <h1 className="text-3xl font-bold text-primary-600 mb-2">Samga Education</h1>
          <p className="text-gray-600">Платформа подготовки к магистратуре</p>
        </div>

        <form onSubmit={handleSubmit} className="space-y-6">
          {error && (
            <div className="bg-red-50 border border-red-200 text-red-600 px-4 py-3 rounded-md text-sm">
              {error}
            </div>
          )}

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Email
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-primary-500 focus:border-transparent"
              placeholder="admin@samga.kz"
              required
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700 mb-2">
              Пароль
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-primary-500 focus:border-transparent"
              placeholder="••••••••"
              required
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full bg-primary-600 text-white py-3 rounded-md font-medium hover:bg-primary-700 disabled:opacity-50 disabled:cursor-not-allowed flex items-center justify-center gap-2 transition-colors"
          >
            <LogIn size={20} />
            {loading ? 'Вход...' : 'Войти'}
          </button>
        </form>

        <div className="mt-8 pt-6 border-t border-gray-200">
          <p className="text-sm text-gray-600 text-center mb-3">Тестовые аккаунты:</p>
          <div className="space-y-2 text-xs text-gray-500">
            <div className="bg-gray-50 p-2 rounded">
              <strong>Admin:</strong> admin@samga.kz / admin123
            </div>
            <div className="bg-gray-50 p-2 rounded">
              <strong>Методист:</strong> methodist@samga.kz / method123
            </div>
            <div className="bg-gray-50 p-2 rounded">
              <strong>Студент:</strong> student@samga.kz / student123
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
EOF

# Root layout
cat > frontend/src/app/layout.tsx << 'EOF'
import type { Metadata } from 'next'
import { Inter } from 'next/font/google'
import '@/styles/globals.css'

const inter = Inter({ subsets: ['latin', 'cyrillic'] })

export const metadata: Metadata = {
  title: 'Samga Education',
  description: 'Платформа подготовки к магистратуре в Казахстане',
}

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="ru">
      <body className={inter.className}>{children}</body>
    </html>
  )
}
EOF

# Root page
cat > frontend/src/app/page.tsx << 'EOF'
'use client';

import { useEffect } from 'react';
import { useRouter } from 'next/navigation';
import { useAuthStore } from '@/lib/store';

export default function Home() {
  const { user } = useAuthStore();
  const router = useRouter();

  useEffect(() => {
    if (!user) {
      router.push('/auth/login');
    } else {
      if (user.role === 'admin') {
        router.push('/admin/users');
      } else if (user.role === 'methodist') {
        router.push('/methodist/upload');
      } else {
        router.push('/student/majors');
      }
    }
  }, [user, router]);

  return (
    <div className="min-h-screen flex items-center justify-center">
      <div className="text-center">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600 mx-auto"></div>
        <p className="mt-4 text-gray-600">Загрузка...</p>
      </div>
    </div>
  );
}
EOF

echo "✅ Основные компоненты созданы!"
echo ""
echo "🎯 Прогресс: 80%"
echo ""
echo "Осталось создать страницы для студента, методиста и админа."
echo "Продолжить? (y/n)"
read -p ">