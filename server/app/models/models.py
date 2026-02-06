"""
数据库模型定义
"""
import enum
from datetime import datetime
from typing import Optional

from sqlalchemy import JSON, Column, DateTime, Enum, ForeignKey, Integer, String, Text, Float
from sqlalchemy.orm import relationship

from app.core.database import Base


class DeviceStatus(str, enum.Enum):
    """设备状态"""
    ONLINE = "online"
    OFFLINE = "offline"
    BUSY = "busy"
    ERROR = "error"


class TaskStatus(str, enum.Enum):
    """任务状态"""
    PENDING = "pending"
    RUNNING = "running"
    COMPLETED = "completed"
    FAILED = "failed"
    CANCELLED = "cancelled"


class Device(Base):
    """设备模型"""
    __tablename__ = "devices"
    
    id = Column(Integer, primary_key=True, index=True)
    device_id = Column(String(64), unique=True, index=True, nullable=False)
    device_name = Column(String(128))
    platform = Column(String(16))  # android/ios
    os_version = Column(String(32))
    app_version = Column(String(32))
    
    # 状态管理
    status = Column(Enum(DeviceStatus), default=DeviceStatus.OFFLINE)
    last_heartbeat = Column(DateTime, default=datetime.utcnow)
    ip_address = Column(String(45))
    
    # AI 配置
    ai_model = Column(String(64), default="gpt-4")
    ai_config = Column(JSON, default=dict)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # 关系
    tasks = relationship("Task", back_populates="device")
    
    def __repr__(self):
        return f"<Device {self.device_id} {self.status}>"


class TestCase(Base):
    """测试用例模型"""
    __tablename__ = "test_cases"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(256), nullable=False)
    description = Column(Text)
    
    # 自然语言测试步骤
    test_steps = Column(Text, nullable=False)
    
    # 预期结果
    expected_result = Column(Text)
    
    # 目标应用
    target_package = Column(String(128))
    target_app_name = Column(String(128))
    
    # 标签和分类
    tags = Column(JSON, default=list)
    category = Column(String(64))
    
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    
    # 关系
    tasks = relationship("Task", back_populates="test_case")


class Task(Base):
    """测试任务模型"""
    __tablename__ = "tasks"
    
    id = Column(Integer, primary_key=True, index=True)
    task_id = Column(String(64), unique=True, index=True)
    
    # 关联
    device_id = Column(String(64), ForeignKey("devices.device_id"))
    test_case_id = Column(Integer, ForeignKey("test_cases.id"))
    
    # 状态
    status = Column(Enum(TaskStatus), default=TaskStatus.PENDING)
    priority = Column(Integer, default=5)  # 1-10, 数字越小优先级越高
    
    # 时间记录
    created_at = Column(DateTime, default=datetime.utcnow)
    started_at = Column(DateTime)
    completed_at = Column(DateTime)
    
    # 结果
    result_summary = Column(Text)
    success_rate = Column(Float)
    
    # 关系
    device = relationship("Device", back_populates="tasks")
    test_case = relationship("TestCase", back_populates="tasks")
    steps = relationship("TaskStep", back_populates="task")
    report = relationship("TestReport", uselist=False, back_populates="task")


class TaskStep(Base):
    """任务执行步骤"""
    __tablename__ = "task_steps"
    
    id = Column(Integer, primary_key=True, index=True)
    task_id = Column(Integer, ForeignKey("tasks.id"))
    
    step_number = Column(Integer)
    action = Column(String(64))  # click, input, swipe, etc.
    target = Column(Text)  # 操作目标描述
    params = Column(JSON)  # 操作参数
    
    # 执行结果
    status = Column(String(16))  # success, failed, skipped
    result = Column(Text)
    screenshot_path = Column(String(512))
    
    # AI 分析
    ai_thinking = Column(Text)  # AI 的思考过程
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    # 关系
    task = relationship("Task", back_populates="steps")


class TestReport(Base):
    """测试报告"""
    __tablename__ = "test_reports"
    
    id = Column(Integer, primary_key=True, index=True)
    task_id = Column(Integer, ForeignKey("tasks.id"))
    
    report_title = Column(String(256))
    summary = Column(Text)
    
    # 统计
    total_steps = Column(Integer)
    passed_steps = Column(Integer)
    failed_steps = Column(Integer)
    
    # 文件路径
    report_path = Column(String(512))
    screenshots_zip = Column(String(512))
    log_path = Column(String(512))
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    # 关系
    task = relationship("Task", back_populates="report")


class AIConfig(Base):
    """AI 配置模型 - 服务端下发的 AI 配置"""
    __tablename__ = "ai_configs"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(64), unique=True)
    
    # AI 提供商配置
    provider = Column(String(32))  # openai, anthropic, local
    model_name = Column(String(64))
    api_key = Column(String(256))
    base_url = Column(String(256))
    
    # 参数
    temperature = Column(Float, default=0.7)
    max_tokens = Column(Integer, default=2000)
    system_prompt = Column(Text)
    
    is_default = Column(Integer, default=0)  # 0/1
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
