# 🔧 Руководство разработчика

## Быстрый старт

```bash
# Запуск всей платформы
./start.sh

# Остановка
./stop.sh

# Полная очистка
./clean.sh
```

## Работа с отдельными сервисами

### Backend

```bash
# Логи
docker-compose logs -f backend

# Выполнить команду в контейнере
docker-compose exec backend python -m app.scripts.create_superuser

# Миграции
docker-compose exec backend alembic revision --autogenerate -m "описание"
docker-compose exec backend alembic upgrade head

# Тесты
docker-compose exec backend pytest
```

### Frontend

```bash
# Логи
docker-compose logs -f frontend

# Установка пакетов
docker-compose exec frontend npm install package-name

# Пересборка
docker-compose restart frontend
```

### PostgreSQL

```bash
# Подключиться к БД
docker-compose exec postgres psql -U samga -d samga_education

# Бэкап
docker-compose exec postgres pg_dump -U samga samga_education > backup.sql

# Восстановление
cat backup.sql | docker-compose exec -T postgres psql -U samga samga_education
```

### Redis

```bash
# Подключиться к Redis
docker-compose exec redis redis-cli -a redis_secret_2025

# Очистить кэш
docker-compose exec redis redis-cli -a redis_secret_2025 FLUSHALL
```

## Структура проекта

```
samga-platform/
├── backend/           # FastAPI приложение
│   ├── app/
│   │   ├── api/      # API endpoints
│   │   ├── core/     # Конфигурация, безопасность
│   │   ├── db/       # База данных
│   │   ├── models/   # SQLAlchemy модели
│   │   ├── schemas/  # Pydantic схемы
│   │   ├── services/ # Бизнес-логика
│   │   └── scripts/  # Утилиты
│   └── uploads/      # Загруженные файлы
├── frontend/         # Next.js приложение
│   └── src/
│       ├── app/      # Страницы (App Router)
│       ├── components/ # React компоненты
│       ├── lib/      # API клиент, утилиты
│       └── types/    # TypeScript типы
└── docker/           # Docker конфигурации
```

## Добавление новых фич

### 1. Новая модель БД

```python
# backend/app/models/new_model.py
from sqlalchemy import Column, String
from app.db.base import Base

class NewModel(Base):
    __tablename__ = "new_models"
    id = Column(String, primary_key=True)
    name = Column(String)
```

```bash
# Создать миграцию
docker-compose exec backend alembic revision --autogenerate -m "add new_model"
docker-compose exec backend alembic upgrade head
```

### 2. Новый API endpoint

```python
# backend/app/api/v1/endpoints/new_endpoint.py
from fastapi import APIRouter

router = APIRouter()

@router.get("/")
async def list_items():
    return {"items": []}
```

Добавить в `backend/app/api/v1/__init__.py`:
```python
from app.api.v1.endpoints import new_endpoint
api_router.include_router(new_endpoint.router, prefix="/new", tags=["new"])
```

### 3. Новая страница

```tsx
// frontend/src/app/new-page/page.tsx
'use client';
import Layout from '@/components/layout/Layout';

export default function NewPage() {
  return (
    <Layout>
      <h1>New Page</h1>
    </Layout>
  );
}
```

## Безопасность

### Защита от SQL injection
- ✅ Используем SQLAlchemy ORM
- ✅ Параметризованные запросы

### Защита ответов
- ✅ Правильные ответы не отправляются клиенту
- ✅ JWT токены для аутентификации
- ✅ CORS настроен

### Кэширование
- ✅ Redis для кэширования тестов
- ✅ Celery для фоновых задач

## Production Checklist

- [ ] Изменить SECRET_KEY в .env
- [ ] Изменить пароли БД и Redis
- [ ] Настроить HTTPS (Let's Encrypt)
- [ ] Включить rate limiting
- [ ] Настроить бэкапы БД
- [ ] Настроить мониторинг (Sentry)
- [ ] Оптимизировать Next.js build
- [ ] Настроить CDN для статики

## Troubleshooting

### Порты заняты
```bash
# Проверить что использует порт
lsof -i :3000
lsof -i :8000

# Или изменить порты в docker-compose.yml
```

### База данных не запускается
```bash
# Удалить volume и пересоздать
docker-compose down -v
docker-compose up -d
```

### Frontend не обновляется
```bash
# Очистить кэш Next.js
docker-compose exec frontend rm -rf .next
docker-compose restart frontend
```
