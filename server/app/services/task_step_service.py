"""
任务步骤服务
处理测试步骤的记录和存储
"""
from typing import Optional

from sqlalchemy.orm import Session

from app.models.models import Task, TaskStatus, TaskStep


class TaskStepService:
    """任务步骤服务"""

    @staticmethod
    def create_step(
        db: Session,
        task_id: str,
        step_number: int,
        action: str,
        target: str,
        params: Optional[dict] = None,
        status: str = "pending",
        result: Optional[str] = None,
        ai_thinking: Optional[str] = None,
    ) -> TaskStep:
        """创建任务步骤记录"""
        # 获取 task 的内部 id
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if not task:
            raise ValueError(f"Task {task_id} not found")

        step = TaskStep(
            task_id=task.id,
            step_number=step_number,
            action=action,
            target=target,
            params=params or {},
            status=status,
            result=result,
            ai_thinking=ai_thinking,
        )
        db.add(step)
        db.commit()
        db.refresh(step)
        return step

    @staticmethod
    def update_step_status(
        db: Session,
        task_id: str,
        step_number: int,
        status: str,
        action: Optional[str] = None,
        target: Optional[str] = None,
        result: Optional[str] = None,
        screenshot_path: Optional[str] = None,
        ai_thinking: Optional[str] = None,
    ) -> Optional[TaskStep]:
        """更新步骤状态（不存在则创建）"""
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if not task:
            return None

        step = (
            db.query(TaskStep)
            .filter(TaskStep.task_id == task.id, TaskStep.step_number == step_number)
            .first()
        )

        if step:
            # 更新现有步骤
            step.status = status
            if result is not None:
                step.result = result
            if screenshot_path is not None:
                step.screenshot_path = screenshot_path
            if ai_thinking is not None:
                step.ai_thinking = ai_thinking
        else:
            # 创建新步骤
            step = TaskStep(
                task_id=task.id,
                step_number=step_number,
                action=action or "unknown",
                target=target or "",
                status=status,
                result=result,
                screenshot_path=screenshot_path,
                ai_thinking=ai_thinking,
            )
            db.add(step)

        db.commit()
        db.refresh(step)
        return step

    @staticmethod
    def get_steps_by_task(db: Session, task_id: str) -> list[TaskStep]:
        """获取任务的所有步骤"""
        task = db.query(Task).filter(Task.task_id == task_id).first()
        if not task:
            return []

        return (
            db.query(TaskStep)
            .filter(TaskStep.task_id == task.id)
            .order_by(TaskStep.step_number)
            .all()
        )
