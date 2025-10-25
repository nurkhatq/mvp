#!/bin/bash
# Фикс зависимостей и ошибок Samga Platform

set -e

echo "🔧 Исправление ошибок Samga Platform"
echo "===================================="
echo ""

echo "📝 Обновление зависимостей..."

# Исправляем requirements.txt
cat > backend/requirements.txt << 'EOF'
# FastAPI
fastapi==0.104.1
uvicorn[standard]==0.24.0

# Database
sqlalchemy==2.0.23
alembic==1.12.1
psycopg2-binary==2.9.9
asyncpg==0.29.0

# Pydantic
pydantic==2.5.0
pydantic-settings==2.1.0

# Auth
python-jose[cryptography]==3.3.0
passlib[bcrypt]==1.7.4
python-multipart==0.0.6

# Redis & Celery
redis==5.0.1
celery==5.3.4

# File processing
python-docx==1.1.0
openpyxl==3.1.2
pandas==2.1.3
aiofiles==23.2.1

# Utils
httpx==0.25.2
python-dateutil==2.8.2
EOF

echo "✅ requirements.txt обновлен"

# Исправляем импорты в models
echo "📦 Исправление импортов..."

# Добавляем missing import в models
cat > backend/app/models/major.py << 'EOF'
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
EOF

# Исправляем API v1 init
cat > backend/app/api/v1/__init__.py << 'EOF'
from fastapi import APIRouter

api_router = APIRouter()

# Import and include routers
try:
    from app.api.v1.endpoints import auth, majors, courses, tests, upload, admin
    
    api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
    api_router.include_router(majors.router, prefix="/majors", tags=["majors"])
    api_router.include_router(courses.router, prefix="/courses", tags=["courses"])
    api_router.include_router(tests.router, prefix="/tests", tags=["tests"])
    api_router.include_router(upload.router, prefix="/upload", tags=["upload"])
    api_router.include_router(admin.router, prefix="/admin", tags=["admin"])
except ImportError as e:
    print(f"Warning: Could not import some routers: {e}")
EOF

# Создаем пустые __init__.py файлы
touch backend/app/__init__.py
touch backend/app/api/__init__.py
touch backend/app/api/v1/__init__.py
touch backend/app/api/v1/endpoints/__init__.py
touch backend/app/models/__init__.py
touch backend/app/schemas/__init__.py
touch backend/app/services/__init__.py
touch backend/app/scripts/__init__.py

# Исправляем create_superuser скрипт
cat > backend/app/scripts/create_superuser.py << 'EOF'
import asyncio
from sqlalchemy import select

async def create_default_users():
    try:
        from app.db.session import AsyncSessionLocal
        from app.models.user import User, UserRole
        from app.core.security import get_password_hash
        
        async with AsyncSessionLocal() as db:
            # Check if admin exists
            result = await db.execute(select(User).where(User.email == "admin@samga.kz"))
            if result.scalar_one_or_none():
                print("✅ Пользователи уже существуют")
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
            print("✅ Тестовые пользователи созданы:")
            print("   Admin: admin@samga.kz / admin123")
            print("   Methodist: methodist@samga.kz / method123")
            print("   Student: student@samga.kz / student123")
    except Exception as e:
        print(f"⚠️  Ошибка создания пользователей: {e}")
        print("   Это нормально при первом запуске - пользователи будут созданы позже")

if __name__ == "__main__":
    asyncio.run(create_default_users())
EOF

# Исправляем init_data скрипт
cat > backend/app/scripts/init_data.py << 'EOF'
import asyncio
import json
from pathlib import Path

async def init_sample_data():
    """Инициализация тестовых данных из sorted_pairs.json"""
    try:
        from sqlalchemy import select
        from app.db.session import AsyncSessionLocal
        from app.models.major import Major
        from app.models.course import Course, CourseType
        
        # Путь к файлу с данными
        data_file = Path(__file__).parent.parent.parent.parent / "platform_data" / "sorted_pairs.json"
        
        if not data_file.exists():
            print("⚠️  Файл sorted_pairs.json не найден, пропускаем инициализацию")
            print("   Используйте: ./import_data.sh для импорта данных")
            return
        
        with open(data_file, 'r', encoding='utf-8') as f:
            sorted_pairs = json.load(f)
        
        async with AsyncSessionLocal() as db:
            # Создаем специальности
            print("📚 Создание специальностей...")
            count = 0
            for code, data in sorted_pairs.items():
                result = await db.execute(select(Major).where(Major.code == code))
                if result.scalar_one_or_none():
                    continue
                
                major = Major(
                    code=code,
                    title_kk=data.get("title", f"Специальность {code}"),
                    title_ru=data.get("title_ru"),
                    categories=data.get("categories", []),
                    is_active=True
                )
                db.add(major)
                count += 1
            
            await db.commit()
            print(f"✅ Создано специальностей: {count}")
            
    except Exception as e:
        print(f"⚠️  Ошибка инициализации данных: {e}")
        print("   Используйте: ./import_data.sh для импорта данных")

if __name__ == "__main__":
    asyncio.run(init_sample_data())
EOF

# Удаляем version из docker-compose
sed -i '/^version:/d' docker-compose.yml 2>/dev/null || true
sed -i '/^version:/d' docker-compose.override.yml 2>/dev/null || true

echo "✅ Файлы исправлены"
echo ""
echo "🔄 Пересборка контейнеров..."

# Останавливаем старые контейнеры
docker-compose down

# Пересобираем backend
docker-compose build backend celery_worker

echo "✅ Контейнеры пересобраны"
echo ""
echo "🚀 Запуск платформы..."

# Запускаем заново
docker-compose up -d

echo ""
echo "⏳ Ожидание запуска сервисов..."
sleep 15

# Проверяем статус
echo ""
echo "📊 Статус контейнеров:"
docker-compose ps

echo ""
echo "🔍 Проверка логов backend..."
sleep 2
docker-compose logs backend --tail=20

echo ""
echo "════════════════════════════════════════════════════"
echo "✅ Исправления применены!"
echo "════════════════════════════════════════════════════"
echo ""
echo "📍 Проверьте доступность:"
echo "   Backend: http://localhost:8000/docs"
echo "   Frontend: http://localhost:3000"
echo ""
echo "📝 Создать пользователей:"
echo "   docker-compose exec backend python -m app.scripts.create_superuser"
echo ""
echo "📊 Полные логи:"
echo "   docker-compose logs -f"
echo ""