#!/bin/bash
# Скрипт для импорта данных из platform_data в базу данных Samga

set -e

echo "📦 Импорт данных platform_data в Samga Education"
echo "================================================"
echo ""

cd samga-platform 2>/dev/null || { echo "❌ Запустите из папки samga-platform"; exit 1; }

# Создаем скрипт импорта данных
cat > backend/app/scripts/import_platform_data.py << 'EOF'
#!/usr/bin/env python3
"""
Импорт данных из platform_data в базу данных
Использование: python -m app.scripts.import_platform_data /path/to/platform_data
"""

import asyncio
import json
import sys
from pathlib import Path
from uuid import UUID, uuid4
from sqlalchemy import select
from app.db.session import AsyncSessionLocal
from app.models.major import Major
from app.models.course import Course, CourseType
from app.models.chapter import Chapter
from app.models.test import Test, TestType
from app.models.question import Question, QuestionType

class DataImporter:
    def __init__(self, data_dir: Path):
        self.data_dir = Path(data_dir)
        self.stats = {
            'majors': 0,
            'courses': 0,
            'chapters': 0,
            'tests': 0,
            'questions': 0,
            'skipped': 0,
            'errors': []
        }
        
        # Маппинг старых ID в новые UUID
        self.course_map = {}
        self.chapter_map = {}
        self.test_map = {}
    
    async def import_all(self):
        """Импортирует все данные"""
        print("🚀 Начинаем импорт данных...")
        print(f"📁 Источник: {self.data_dir}")
        print("")
        
        async with AsyncSessionLocal() as db:
            # 1. Импортируем специальности
            await self.import_majors(db)
            
            # 2. Импортируем курсы
            await self.import_courses(db)
            
            # 3. Импортируем главы
            await self.import_chapters(db)
            
            # 4. Импортируем тесты
            await self.import_tests(db)
            
            # 5. Импортируем вопросы
            await self.import_questions(db)
            
            await db.commit()
        
        self.print_stats()
    
    async def import_majors(self, db):
        """Импорт специальностей из sorted_pairs.json"""
        print("📚 Импорт специальностей...")
        
        sorted_pairs_file = self.data_dir / "sorted_pairs.json"
        if not sorted_pairs_file.exists():
            print("⚠️  sorted_pairs.json не найден")
            return
        
        with open(sorted_pairs_file, 'r', encoding='utf-8') as f:
            sorted_pairs = json.load(f)
        
        for code, data in sorted_pairs.items():
            # Проверяем существует ли
            result = await db.execute(select(Major).where(Major.code == code))
            if result.scalar_one_or_none():
                self.stats['skipped'] += 1
                continue
            
            major = Major(
                code=code,
                title_kk=data.get("title", f"Специальность {code}"),
                title_ru=data.get("title_ru"),
                categories=data.get("categories", []),
                is_active=True
            )
            db.add(major)
            self.stats['majors'] += 1
        
        await db.flush()
        print(f"   ✅ Создано специальностей: {self.stats['majors']}")
        print("")
    
    async def import_courses(self, db):
        """Импорт курсов из courses.json"""
        print("📖 Импорт курсов...")
        
        courses_file = self.data_dir / "courses.json"
        if not courses_file.exists():
            print("⚠️  courses.json не найден")
            return
        
        with open(courses_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        courses_data = data.get("courses", data) if isinstance(data, dict) else data
        
        for course_data in courses_data:
            old_id = course_data.get("course_id")
            
            # Проверяем существует ли по названию
            title = course_data.get("course_title", "")
            result = await db.execute(select(Course).where(Course.title == title))
            if result.scalar_one_or_none():
                self.stats['skipped'] += 1
                continue
            
            # Определяем тип курса
            course_type = self.detect_course_type(title)
            
            # Извлекаем major_code из названия
            major_code = self.extract_major_code(title)
            
            new_id = uuid4()
            course = Course(
                id=new_id,
                code=f"COURSE_{old_id}",
                title=title,
                course_type=course_type,
                major_code=major_code,
                price=course_data.get("price", 35000),
                is_active=True
            )
            db.add(course)
            self.course_map[old_id] = new_id
            self.stats['courses'] += 1
        
        await db.flush()
        print(f"   ✅ Создано курсов: {self.stats['courses']}")
        print("")
    
    async def import_chapters(self, db):
        """Импорт глав из chapters.json"""
        print("📑 Импорт глав...")
        
        chapters_file = self.data_dir / "chapters.json"
        if not chapters_file.exists():
            print("⚠️  chapters.json не найден")
            return
        
        with open(chapters_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        chapters_data = data.get("chapters", data) if isinstance(data, dict) else data
        
        for chapter_data in chapters_data:
            old_id = chapter_data.get("chapter_id")
            old_course_id = chapter_data.get("course_id")
            
            # Пропускаем если курс не был импортирован
            if old_course_id not in self.course_map:
                continue
            
            new_id = uuid4()
            chapter = Chapter(
                id=new_id,
                course_id=self.course_map[old_course_id],
                title=chapter_data.get("chapter_title", "Без названия"),
                order=chapter_data.get("order", old_id if isinstance(old_id, int) else 0),
                video_links=chapter_data.get("video_links", []),
                is_locked=True
            )
            db.add(chapter)
            self.chapter_map[old_id] = new_id
            self.stats['chapters'] += 1
        
        await db.flush()
        print(f"   ✅ Создано глав: {self.stats['chapters']}")
        print("")
    
    async def import_tests(self, db):
        """Импорт тестов из tests.json"""
        print("📝 Импорт тестов...")
        
        tests_file = self.data_dir / "tests.json"
        if not tests_file.exists():
            print("⚠️  tests.json не найден")
            return
        
        with open(tests_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        tests_data = data.get("tests", data) if isinstance(data, dict) else data
        
        for test_data in tests_data:
            old_test_id = test_data.get("test_id")
            old_chapter_id = test_data.get("chapter_id")
            
            # Пропускаем если глава не была импортирована
            if old_chapter_id not in self.chapter_map:
                continue
            
            # Пытаемся преобразовать старый ID в UUID
            try:
                new_test_id = UUID(old_test_id) if isinstance(old_test_id, str) else uuid4()
            except:
                new_test_id = uuid4()
            
            test = Test(
                id=new_test_id,
                chapter_id=self.chapter_map[old_chapter_id],
                title=test_data.get("test_title", test_data.get("title", "Без названия")),
                test_type=TestType.CHAPTER,
                time_limit_minutes=test_data.get("time_limit", test_data.get("time_limit_minutes", 30)),
                passing_score=test_data.get("passing_score", 70)
            )
            db.add(test)
            self.test_map[old_test_id] = new_test_id
            self.stats['tests'] += 1
        
        await db.flush()
        print(f"   ✅ Создано тестов: {self.stats['tests']}")
        print("")
    
    async def import_questions(self, db):
        """Импорт вопросов из questions.json или из тестов"""
        print("❓ Импорт вопросов...")
        
        # Пробуем questions.json
        questions_file = self.data_dir / "questions.json"
        if questions_file.exists():
            await self._import_from_questions_file(db, questions_file)
        else:
            # Импортируем из tests.json
            await self._import_from_tests_file(db)
        
        await db.flush()
        print(f"   ✅ Создано вопросов: {self.stats['questions']}")
        print("")
    
    async def _import_from_questions_file(self, db, questions_file):
        """Импорт из отдельного файла questions.json"""
        with open(questions_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        questions_data = data.get("questions", data) if isinstance(data, dict) else data
        
        for idx, q_data in enumerate(questions_data, 1):
            old_test_id = q_data.get("test_id")
            
            # Пропускаем если тест не был импортирован
            if old_test_id not in self.test_map:
                continue
            
            await self._create_question(db, q_data, old_test_id, idx)
    
    async def _import_from_tests_file(self, db):
        """Импорт вопросов из tests.json (если они там есть)"""
        tests_file = self.data_dir / "tests.json"
        if not tests_file.exists():
            return
        
        with open(tests_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        tests_data = data.get("tests", data) if isinstance(data, dict) else data
        
        for test_data in tests_data:
            old_test_id = test_data.get("test_id")
            questions = test_data.get("questions", [])
            
            if not questions or old_test_id not in self.test_map:
                continue
            
            for idx, q_data in enumerate(questions, 1):
                await self._create_question(db, q_data, old_test_id, idx)
    
    async def _create_question(self, db, q_data, old_test_id, order):
        """Создает один вопрос"""
        try:
            question_id = q_data.get("id")
            if isinstance(question_id, str):
                try:
                    question_id = UUID(question_id)
                except:
                    question_id = uuid4()
            else:
                question_id = uuid4()
            
            # Определяем тип вопроса
            q_type = q_data.get("type", q_data.get("question_type", "single"))
            if q_type == "multiple":
                question_type = QuestionType.MULTIPLE
            else:
                question_type = QuestionType.SINGLE
            
            question = Question(
                id=question_id,
                test_id=self.test_map[old_test_id],
                question_text=q_data.get("question_text", ""),
                question_type=question_type,
                options=q_data.get("options", []),
                difficulty=q_data.get("level", q_data.get("difficulty", "A")),
                order=q_data.get("order", order)
            )
            db.add(question)
            self.stats['questions'] += 1
        except Exception as e:
            self.stats['errors'].append(f"Ошибка при создании вопроса: {e}")
    
    def detect_course_type(self, title: str) -> CourseType:
        """Определяет тип курса по названию"""
        title_lower = title.lower()
        
        if 'англ' in title_lower or 'english' in title_lower:
            return CourseType.ENGLISH
        elif 'тго' in title_lower or 'готовность' in title_lower:
            return CourseType.TGO
        else:
            return CourseType.PROFILE
    
    def extract_major_code(self, title: str) -> str:
        """Извлекает код специальности из названия"""
        import re
        match = re.search(r'M\d{3}', title)
        return match.group(0) if match else None
    
    def print_stats(self):
        """Выводит статистику импорта"""
        print("")
        print("═" * 60)
        print("📊 СТАТИСТИКА ИМПОРТА")
        print("═" * 60)
        print(f"✅ Специальностей: {self.stats['majors']}")
        print(f"✅ Курсов: {self.stats['courses']}")
        print(f"✅ Глав: {self.stats['chapters']}")
        print(f"✅ Тестов: {self.stats['tests']}")
        print(f"✅ Вопросов: {self.stats['questions']}")
        print(f"⏭️  Пропущено (уже существует): {self.stats['skipped']}")
        
        if self.stats['errors']:
            print(f"⚠️  Ошибок: {len(self.stats['errors'])}")
            for error in self.stats['errors'][:5]:
                print(f"   - {error}")
            if len(self.stats['errors']) > 5:
                print(f"   ... и еще {len(self.stats['errors']) - 5} ошибок")
        
        print("═" * 60)
        print("")

async def main():
    if len(sys.argv) < 2:
        print("❌ Использование: python -m app.scripts.import_platform_data <путь_к_platform_data>")
        print("")
        print("Пример:")
        print("  python -m app.scripts.import_platform_data /d/samga/platform_data")
        print("  python -m app.scripts.import_platform_data ../platform_data_v2")
        sys.exit(1)
    
    data_dir = Path(sys.argv[1])
    
    if not data_dir.exists():
        print(f"❌ Папка не найдена: {data_dir}")
        sys.exit(1)
    
    print(f"📂 Найдена папка: {data_dir}")
    print("")
    
    # Проверяем наличие необходимых файлов
    required_files = ["sorted_pairs.json"]
    optional_files = ["courses.json", "chapters.json", "tests.json", "questions.json"]
    
    missing_required = [f for f in required_files if not (data_dir / f).exists()]
    if missing_required:
        print(f"❌ Отсутствуют обязательные файлы: {', '.join(missing_required)}")
        sys.exit(1)
    
    available_files = [f for f in optional_files if (data_dir / f).exists()]
    print(f"📄 Доступные файлы: {', '.join(['sorted_pairs.json'] + available_files)}")
    print("")
    
    # Запускаем импорт
    importer = DataImporter(data_dir)
    await importer.import_all()
    
    print("🎉 Импорт завершен!")
    print("")
    print("💡 Следующие шаги:")
    print("   1. Проверьте данные в админ-панели")
    print("   2. Предоставьте доступ студентам к курсам")
    print("   3. Начните тестирование")

if __name__ == "__main__":
    asyncio.run(main())
EOF

chmod +x backend/app/scripts/import_platform_data.py

# Создаем удобный wrapper скрипт
cat > import_data.sh << 'EOF'
#!/bin/bash
# Wrapper для импорта данных

echo "📦 Импорт данных в Samga Education"
echo "=================================="
echo ""

# Проверка что платформа запущена
if ! docker-compose ps | grep -q "samga_backend"; then
    echo "⚠️  Платформа не запущена!"
    echo "   Запустите сначала: ./start.sh"
    echo ""
    exit 1
fi

# Получаем путь к данным
if [ -z "$1" ]; then
    echo "❓ Укажите путь к папке platform_data:"
    echo ""
    echo "Примеры:"
    echo "  ./import_data.sh /d/samga/platform_data"
    echo "  ./import_data.sh ../platform_data_v2"
    echo "  ./import_data.sh D:/samga/platform_data"
    echo ""
    read -p "Путь к данным: " DATA_PATH
else
    DATA_PATH="$1"
fi

# Конвертируем Windows путь если нужно
if [[ "$DATA_PATH" =~ ^[A-Za-z]: ]]; then
    # Конвертируем D:\path\to\data -> /d/path/to/data
    DRIVE_LETTER=$(echo "$DATA_PATH" | cut -c1 | tr '[:upper:]' '[:lower:]')
    REST_PATH=$(echo "$DATA_PATH" | cut -c4- | sed 's/\\/\//g')
    DATA_PATH="/$DRIVE_LETTER/$REST_PATH"
fi

echo ""
echo "📂 Путь к данным: $DATA_PATH"

# Проверяем существует ли папка
if [ ! -d "$DATA_PATH" ]; then
    echo "❌ Папка не найдена: $DATA_PATH"
    exit 1
fi

echo "✅ Папка найдена"
echo ""

# Проверяем наличие sorted_pairs.json
if [ ! -f "$DATA_PATH/sorted_pairs.json" ]; then
    echo "❌ Файл sorted_pairs.json не найден в папке"
    echo "   Убедитесь что указали правильный путь"
    exit 1
fi

echo "🔍 Найдены файлы:"
ls -lh "$DATA_PATH"/*.json 2>/dev/null || echo "   (нет JSON файлов)"
echo ""

# Подтверждение
echo "⚠️  ВНИМАНИЕ: Это добавит данные в базу!"
echo "   Существующие данные не будут удалены"
echo ""
read -p "Продолжить импорт? (y/n) " -n 1 -r
echo
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Импорт отменен"
    exit 0
fi

# Запускаем импорт
echo "🚀 Запуск импорта..."
echo ""

docker-compose exec backend python -m app.scripts.import_platform_data "$DATA_PATH"

echo ""
echo "✅ Готово!"
echo ""
echo "📍 Проверьте результат:"
echo "   http://localhost:3000/admin/courses"
echo ""
EOF

chmod +x import_data.sh

# Обновляем README с инструкцией по импорту
cat >> README.md << 'EOF'

## 📥 Импорт существующих данных

Если у вас уже есть данные в папке `platform_data` или `platform_data_v2`:

### Быстрый импорт:

```bash
# Запустите платформу (если еще не запущена)
./start.sh

# Импортируйте данные
./import_data.sh /путь/к/platform_data
```

### Примеры путей:

```bash
# Windows (Git Bash)
./import_data.sh D:/samga/platform_data
./import_data.sh /d/samga/platform_data_v2

# Linux/Mac
./import_data.sh ~/Documents/samga/platform_data
./import_data.sh ../platform_data_v2
```

### Что будет импортировано:

- ✅ **Специальности** из `sorted_pairs.json` (153 специальности)
- ✅ **Курсы** из `courses.json`
- ✅ **Главы** из `chapters.json`
- ✅ **Тесты** из `tests.json`
- ✅ **Вопросы** из `questions.json` или из тестов

### Структура файлов:

```
platform_data/
├── sorted_pairs.json    # Обязательно!
├── courses.json         # Опционально
├── chapters.json        # Опционально
├── tests.json          # Опционально
└── questions.json      # Опционально
```

### После импорта:

1. Зайдите как админ: http://localhost:3000/admin/courses
2. Проверьте что курсы импортированы
3. Предоставьте студентам доступ к курсам
4. Начните тестирование!

### Troubleshooting:

**Ошибка "папка не найдена":**
- Проверьте правильность пути
- Используйте абсолютный путь
- В Windows используйте формат: `/d/path/to/data`

**Файлы не импортируются:**
- Проверьте что `sorted_pairs.json` существует
- Проверьте формат JSON файлов
- Смотрите логи: `docker-compose logs backend`

**Дубликаты:**
- Скрипт автоматически пропускает существующие записи
- Можно запускать импорт несколько раз безопасно

EOF

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  ✅ СКРИПТ ИМПОРТА ДАННЫХ СОЗДАН!"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "📦 Что создано:"
echo "   ✓ backend/app/scripts/import_platform_data.py"
echo "   ✓ import_data.sh (wrapper скрипт)"
echo ""
echo "📝 Как использовать:"
echo ""
echo "   1. Запустите платформу:"
echo "      ./start.sh"
echo ""
echo "   2. Импортируйте ваши данные:"
echo "      ./import_data.sh /путь/к/platform_data"
echo ""
echo "   Примеры путей:"
echo "      ./import_data.sh D:/samga/platform_data"
echo "      ./import_data.sh /d/samga/platform_data_v2"
echo "      ./import_data.sh ../platform_data_v2"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo ""