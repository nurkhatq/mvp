from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings

app = FastAPI(
    title="Samga Education API",
    version="1.0.0",
    docs_url="/docs"
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000", "http://localhost", "http://127.0.0.1:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.on_event("startup")
async def startup():
    """Создание таблиц при запуске"""
    from app.db.session import engine
    from app.db.base import Base
    
    # Импортируем все модели чтобы они были зарегистрированы
    import app.models.user
    import app.models.major
    import app.models.course
    import app.models.chapter
    import app.models.test
    import app.models.question
    import app.models.user_access
    import app.models.test_attempt
    
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    
    print("✅ База данных готова")

# Импортируем роутеры ПОСЛЕ создания app
try:
    from app.api.v1 import api_router
    app.include_router(api_router, prefix="/api/v1")
except ImportError as e:
    print(f"⚠️ Не все роутеры загружены: {e}")

@app.get("/")
async def root():
    return {
        "message": "Samga Education API",
        "version": "1.0.0",
        "status": "running"
    }

@app.get("/health")
async def health():
    return {"status": "healthy"}
