# ��� Samga Education Platform

Платформа для подготовки к магистратуре в Казахстане.

## ��� Быстрый старт

### Предварительные требования
- Docker & Docker Compose
- Git

### Установка и запуск

```bash
# 1. Клонировать репозиторий
git clone <your-repo-url>
cd samga-platform

# 2. Запустить все сервисы
docker-compose up -d

# 3. Применить миграции
docker-compose exec backend alembic upgrade head

# 4. Создать суперпользователя
docker-compose exec backend python -m app.scripts.create_superuser
```

### Доступ к приложению

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8000
- **API Docs**: http://localhost:8000/docs

### Тестовые пользователи

После первого запуска будут созданы:

- **Админ**: admin@samga.kz / admin123
- **Методист**: methodist@samga.kz / method123
- **Студент**: student@samga.kz / student123

## �� Технологии

- **Frontend**: Next.js 14, TypeScript, Tailwind CSS
- **Backend**: FastAPI, SQLAlchemy, Celery
- **Database**: PostgreSQL 15
- **Cache**: Redis 7
- **Reverse Proxy**: Nginx

## ��� Разработка

```bash
# Логи всех сервисов
docker-compose logs -f

# Только backend
docker-compose logs -f backend

# Перезапуск сервиса
docker-compose restart backend

# Остановка всех сервисов
docker-compose down

# Полная очистка (включая volumes)
docker-compose down -v
```

## ��� Документация

См. папку `docs/` для подробной документации.

## 🎯 Быстрый старт (One-liner)

```bash
./start.sh
```

Затем откройте http://localhost:3000 и войдите как:
- **Admin**: admin@samga.kz / admin123
- **Методист**: methodist@samga.kz / method123  
- **Студент**: student@samga.kz / student123

## 📸 Скриншоты функционала

### Студент
- Выбор специальности из 153 доступных
- Просмотр курсов M120 и M122
- Прохождение тестов с таймером
- Защищённые ответы (не видны в DevTools)

### Методист
- Загрузка DOCX файлов
- Автоматический парсинг тестов
- Отслеживание статуса обработки

### Админ
- Управление пользователями
- Предоставление/отзыв доступа к курсам
- Просмотр всех курсов

## 🔒 Безопасность

- ✅ JWT аутентификация
- ✅ Роли: admin, methodist, student
- ✅ Правильные ответы не отправляются клиенту
- ✅ Redis кэширование для производительности
- ✅ Celery для фоновой обработки файлов
- ✅ Nginx reverse proxy

## 📦 Технологии

**Frontend:**
- Next.js 14 (App Router)
- TypeScript
- Tailwind CSS
- Zustand (state management)
- Axios

**Backend:**
- FastAPI
- SQLAlchemy (async)
- PostgreSQL 15
- Redis 7
- Celery
- Python-docx (парсинг)
- Alembic (миграции)

**DevOps:**
- Docker & Docker Compose
- Nginx (reverse proxy)

## 📊 Архитектура

```
┌─────────────┐     ┌─────────────┐     ┌──────────────┐
│   Nginx     │────▶│  Next.js    │────▶│   FastAPI    │
│  (Port 80)  │     │ (Port 3000) │     │  (Port 8000) │
└─────────────┘     └─────────────┘     └──────┬───────┘
                                               │
                    ┌──────────────────────────┼────────────┐
                    │                          │            │
              ┌─────▼──────┐          ┌───────▼──────┐ ┌──▼────┐
              │ PostgreSQL │          │    Redis     │ │Celery │
              │ (Port 5432)│          │ (Port 6379)  │ │Worker │
              └────────────┘          └──────────────┘ └───────┘
```

## 🗂 Структура базы данных

### Основные таблицы:
- **users** - Пользователи системы
- **majors** - Специальности (M001-M153)
- **courses** - Курсы (English, ТГО, Профильные)
- **chapters** - Главы курсов
- **tests** - Тесты
- **questions** - Вопросы с вариантами
- **test_attempts** - Попытки прохождения тестов
- **user_access** - Права доступа к курсам

### Связи:
```
Major (1) ──▶ (N) Course
Course (1) ──▶ (N) Chapter
Chapter (1) ──▶ (N) Test
Test (1) ──▶ (N) Question
User (1) ──▶ (N) TestAttempt
User (N) ──▶ (N) Course (через UserAccess)
```

## 🎓 Бизнес-логика

### Структура экзамена в магистратуру КЗ:

**Блок 1: Английский язык** (40 вопросов)
**Блок 2: ТГО** (40 вопросов) 
**Блок 3: Профильные предметы** (2 × 60 = 120 вопросов)

**Итого:** 200 вопросов, ~3 часа

### Доступные специальности:
- ✅ M120 - Маркшейдерлік іс (Геодезия + Маркшейдерия)
- ✅ M122 - Сәулет (Архитектура)
- ⏳ M001-M153 - Полный список в sorted_pairs.json

## 🔄 Workflow

### Методист загружает тест:
1. Методист заходит в систему
2. Загружает DOCX файл через форму
3. Celery в фоне парсит файл
4. Создаются Test и Questions в БД
5. Методист получает уведомление о результате

### Студент проходит тест:
1. Выбирает специальность (например M120)
2. Видит доступные курсы (при наличии доступа)
3. Начинает тест (вопросы без правильных ответов)
4. Таймер отсчитывает время
5. Отправляет ответы на сервер
6. Сервер проверяет и возвращает результат
7. Результат сохраняется в test_attempts

### Админ управляет доступом:
1. Видит всех пользователей
2. Для каждого может grant/revoke доступ к курсам
3. Создает новые курсы
4. Управляет специальностями

## 📝 Формат DOCX файла

```
1-тақырып. Геодезияда қабылданған биіктік. 120 сұрақ

1. Геодезияда координаталар жүйесі нені білдіреді?
A) Жердің радиусын өлшеу әдісі
B) Спутниктердің қозғалысын бақылау  
C) Жер бетіндегі нүктелердің кеңістіктік орнын санмен сипаттау жүйесі *
D) Жер сілкінісін болжау
E) Атмосфера қысымын анықтау

2. Следующий вопрос...
```

**Правила:**
- Первая строка = тема теста
- Вопросы нумерованы: 1. 2. 3. и т.д.
- Варианты: A) B) C) D) E) F) G) H)
- Правильный ответ помечен `*` или словом "дұрыс"

## 🚀 Команды разработки

```bash
# Запуск
./start.sh

# Остановка
./stop.sh

# Полная очистка (удаляет все данные!)
./clean.sh

# Логи всех сервисов
docker-compose logs -f

# Логи конкретного сервиса
docker-compose logs -f backend
docker-compose logs -f frontend

# Перезапуск сервиса
docker-compose restart backend

# Выполнить команду в контейнере
docker-compose exec backend python -m app.scripts.create_superuser

# Подключиться к БД
docker-compose exec postgres psql -U samga -d samga_education

# Redis CLI
docker-compose exec redis redis-cli -a redis_secret_2025

# Миграции БД
docker-compose exec backend alembic revision --autogenerate -m "описание"
docker-compose exec backend alembic upgrade head
```

## 🧪 Тестирование

### Вручную:
1. Зайти как студент → выбрать специальность → начать тест
2. Проверить что правильные ответы не видны в Network tab
3. Пройти тест → проверить результат
4. Зайти как методист → загрузить DOCX
5. Зайти как админ → предоставить доступ студенту

### API тестирование:
Откройте http://localhost:8000/docs для Swagger UI

## 🔐 Безопасность в production

### Обязательно изменить:

**Backend (.env):**
```bash
SECRET_KEY=ваш_супер_секретный_ключ_2025
DATABASE_URL=postgresql://user:password@host:5432/db
REDIS_URL=redis://:password@host:6379/0
```

**Docker Compose:**
```yaml
postgres:
  environment:
    POSTGRES_PASSWORD: сложный_пароль

redis:
  command: redis-server --requirepass сложный_пароль
```

### Настроить HTTPS:
```bash
# Получить SSL сертификат (Let's Encrypt)
sudo certbot --nginx -d samga.kz
```

### Rate Limiting:
```python
# backend/app/main.py
from slowapi import Limiter
limiter = Limiter(key_func=get_remote_address)
app.state.limiter = limiter
```

## 📈 Мониторинг

### Prometheus + Grafana:
```yaml
# Добавить в docker-compose.yml
prometheus:
  image: prom/prometheus
  ports:
    - "9090:9090"

grafana:
  image: grafana/grafana
  ports:
    - "3001:3000"
```

### Sentry (error tracking):
```python
import sentry_sdk
sentry_sdk.init(dsn="your-dsn")
```

## 🎯 Roadmap

### MVP (Готово ✅)
- [x] Аутентификация и роли
- [x] CRUD для специальностей и курсов
- [x] Прохождение тестов студентами
- [x] Загрузка и парсинг DOCX
- [x] Управление доступом админом
- [x] Защита ответов

### Version 1.1 (Следующий этап)
- [ ] Статистика для студентов (история попыток)
- [ ] Видео-уроки в курсах
- [ ] Пояснения к вопросам
- [ ] Режим "Пробный экзамен" (200 вопросов)
- [ ] Экспорт результатов в Excel
- [ ] Email уведомления
- [ ] Оплата через Kaspi/CloudPayments

### Version 2.0 (Долгосрочные цели)
- [ ] Мобильное приложение (React Native)
- [ ] AI-помощник для вопросов
- [ ] Геймификация (достижения, рейтинг)
- [ ] Форум для студентов
- [ ] Вебинары и live-трансляции
- [ ] Интеграция с Telegram Bot

## 🤝 Контрибуция

1. Fork проекта
2. Создайте feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit изменения (`git commit -m 'Add some AmazingFeature'`)
4. Push в branch (`git push origin feature/AmazingFeature`)
5. Откройте Pull Request

## 📄 Лицензия

MIT License - свободное использование для образовательных целей.

## 👥 Команда

**Samga Education Team**
- Backend: FastAPI + PostgreSQL
- Frontend: Next.js + TypeScript
- DevOps: Docker + Nginx

## 📞 Поддержка

- **Email:** support@samga.kz
- **Telegram:** @samga_edu
- **Docs:** https://docs.samga.kz

---

**Made with ❤️ in Kazakhstan 🇰🇿**

*Для подготовки будущих магистров*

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

