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
