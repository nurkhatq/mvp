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
