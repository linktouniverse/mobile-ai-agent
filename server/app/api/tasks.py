"""
任务管理 API
"""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.schemas import TaskCreate, TaskDetailResponse, TaskListResponse, TaskResponse
from app.services.task_service import TaskService
from app.websocket.manager import manager

router = APIRouter(prefix="/tasks", tags=["tasks"])


@router.get("", response_model=TaskListResponse)
async def list_tasks(
    device_id: Optional[str] = Query(None),
    status: Optional[str] = Query(None, description="状态: pending/running/completed/failed/cancelled"),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db: Session = Depends(get_db)
):
    """获取任务列表"""
    tasks, total = TaskService.get_tasks(db, device_id, status, skip, limit)
    return TaskListResponse(
        tasks=[TaskResponse.model_validate(t) for t in tasks],
        total=total
    )


@router.get("/{task_id}", response_model=TaskDetailResponse)
async def get_task(task_id: str, db: Session = Depends(get_db)):
    """获取任务详情"""
    task = TaskService.get_task(db, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="任务不存在")
    return task


@router.post("", response_model=TaskResponse)
async def create_task(task_data: TaskCreate, db: Session = Depends(get_db)):
    """创建测试任务"""
    # 检查设备是否在线
    if not manager.is_connected(task_data.device_id):
        raise HTTPException(status_code=400, detail="设备不在线")
    
    task = TaskService.create_task(db, task_data)
    if not task:
        raise HTTPException(status_code=400, detail="创建任务失败，设备可能不在线")
    
    return task


@router.post("/{task_id}/cancel")
async def cancel_task(task_id: str, db: Session = Depends(get_db)):
    """取消任务"""
    task = TaskService.cancel_task(db, task_id)
    if not task:
        raise HTTPException(status_code=404, detail="任务不存在或无法取消")
    return {"message": "任务已取消"}
