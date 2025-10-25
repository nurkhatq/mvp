import asyncio
import sys

async def create_default_users():
    try:
        # Импортируем только внутри функции
        from sqlalchemy import select, text
        from app.db.session import AsyncSessionLocal, engine
        from app.db.base import Base
        
        # Импортируем модели
        import app.models.user as user_module
        import app.models.major
        import app.models.course
        import app.models.chapter
        import app.models.test
        import app.models.question
        import app.models.user_access
        import app.models.test_attempt
        
        from app.core.security import get_password_hash
        
        User = user_module.User
        UserRole = user_module.UserRole
        
        # Создаём таблицы
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
        
        print("✅ Таблицы созданы")
        
        async with AsyncSessionLocal() as db:
            # Проверяем есть ли админ
            result = await db.execute(select(User).where(User.email == "admin@samga.kz"))
            if result.scalar_one_or_none():
                print("✅ Пользователи уже существуют")
                return
            
            # Создаём пользователей
            users = [
                User(
                    email="admin@samga.kz",
                    full_name="Admin User",
                    role=UserRole.ADMIN,
                    hashed_password=get_password_hash("admin123"),
                    is_active=True,
                    is_verified=True
                ),
                User(
                    email="methodist@samga.kz",
                    full_name="Методист Тестовый",
                    role=UserRole.METHODIST,
                    hashed_password=get_password_hash("method123"),
                    is_active=True,
                    is_verified=True
                ),
                User(
                    email="student@samga.kz",
                    full_name="Студент Тестовый",
                    role=UserRole.STUDENT,
                    hashed_password=get_password_hash("student123"),
                    is_active=True,
                    is_verified=True
                )
            ]
            
            for user in users:
                db.add(user)
            
            await db.commit()
            
            print("✅ Пользователи созданы:")
            print("   🔴 Admin: admin@samga.kz / admin123")
            print("   🔵 Методист: methodist@samga.kz / method123")
            print("   🟢 Студент: student@samga.kz / student123")
            
    except Exception as e:
        print(f"❌ Ошибка: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

if __name__ == "__main__":
    asyncio.run(create_default_users())
