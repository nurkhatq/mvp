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
