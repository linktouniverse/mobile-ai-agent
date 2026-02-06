"""
任务管理服务
"""
import uuid
from datetime import datetime
from typing import List, Optional

from sqlalchemy.orm import Session

from app.models.models import Device, DeviceStatus, Task, TaskStatus, TestCase
from app.schemas.schemas import TaskCreate


class TaskService:
    """任务服务"""
    
    @staticmethod
    def create_task(db: Session, task_data: TaskCreate) -> Optional[Task]:
        """创建测试任务"""
        # 检查设备是否存在且在线
        device = db.query(Device).filter(Device.device_id == task_data.device_id).first()
        if not device:
            return None
        if device.status not in [DeviceStatus.ONLINE, DeviceStatus.BUSY]:
            return None
        
        # 检查测试用例是否存在
        test_case = db.query(TestCase).filter(TestCase.id == task_data.test_case_id).first()
        if not test_case:
            return None
        
        # 创建任务
        task = Task(
            task_id=str(uuid.uuid4())[:8],
            device_id=task_data.device_id,
            test_case_id=task_data.test_case_id,
            status=TaskStatus.PENDING,
            priority=task_data.priority
        )
        db.add(task)
        db.commit()
        db.refresh(task)
        
        return task
    
    @staticmethod
    def get_task(db: Session, task_id: str) -> Optional[Task]:
        """获取任务"""
        return db.query(Task).filter(Task.task_id == task_id).first()
    
    @staticmethod
    def get_tasks(
        db: Session,
        device_id: Optional[str] = None,
        status: Optional[str] = None,
        skip: int = 0,
        limit: int = 100
    ) -> tuple[List[Task], int]:
        """获取任务列表"""
        query = db.query(Task)
        
        if device_id:
            query = query.filter(Task.device_id == device_id)
        if status:
            query = query.filter(Task.status == status)
        
        total = query.count()
        tasks = query.order_by(Task.created_at.desc()).offset(skip).limit(limit).all()
        
        return tasks, total
    
    @staticmethod
    def start_task(db: Session, task_id: str) -> Optional[Task]:
        """开始执行任务"""
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if task and task.status == TaskStatus.PENDING:
            task.status = TaskStatus.RUNNING
            task.started_at = datetime.utcnow()
            db.commit()
            db.refresh(task)
        return task
    
    @staticmethod
    def complete_task(
        db: Session,
        task_id: str,
        status: str,
        summary: str,
        success_rate: float
    ) -> Optional[Task]:
        """完成任务"""
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if task:
            task.status = TaskStatus.COMPLETED if status == "completed" else TaskStatus.FAILED
            task.completed_at = datetime.utcnow()
            task.result_summary = summary
            task.success_rate = success_rate
            db.commit()
            db.refresh(task)
        return task
    
    @staticmethod
    def cancel_task(db: Session, task_id: str) -> Optional[Task]:
        """取消任务"""
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if task and task.status in [TaskStatus.PENDING, TaskStatus.RUNNING]:
            task.status = TaskStatus.CANCELLED
            task.completed_at = datetime.utcnow()
            db.commit()
            db.refresh(task)
        return task
    
    @staticmethod
    def get_pending_tasks_for_device(db: Session, device_id: str) -> List[Task]:
        """获取设备待执行任务"""
        return db.query(Task).filter(
            Task.device_id == device_id,
            Task.status == TaskStatus.PENDING
        ).order_by(Task.priority.asc()).all()
