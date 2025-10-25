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
