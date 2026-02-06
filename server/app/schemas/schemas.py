"""
Pydantic 数据模型 (API 请求/响应)
"""
from datetime import datetime
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, Field


# ==================== 设备相关 ====================

class DeviceBase(BaseModel):
    device_id: str
    device_name: Optional[str] = None
    platform: Optional[str] = None
    os_version: Optional[str] = None
    app_version: Optional[str] = None


class DeviceRegister(DeviceBase):
    """设备注册请求"""
    pass


class DeviceHeartbeat(BaseModel):
    """设备心跳"""
    device_id: str
    status: str = "online"
    timestamp: datetime = Field(default_factory=datetime.utcnow)


class DeviceResponse(DeviceBase):
    """设备信息响应"""
    id: int
    status: str
    last_heartbeat: Optional[datetime]
    ip_address: Optional[str]
    ai_model: str
    ai_config: Dict[str, Any]
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


class DeviceListResponse(BaseModel):
    """设备列表响应"""
    devices: List[DeviceResponse]
    total: int


# ==================== 测试用例相关 ====================

class TestCaseBase(BaseModel):
    name: str
    description: Optional[str] = None
    test_steps: str
    expected_result: Optional[str] = None
    target_package: Optional[str] = None
    target_app_name: Optional[str] = None
    tags: List[str] = Field(default_factory=list)
    category: Optional[str] = None


class TestCaseCreate(TestCaseBase):
    """创建测试用例"""
    pass


class TestCaseUpdate(BaseModel):
    """更新测试用例"""
    name: Optional[str] = None
    description: Optional[str] = None
    test_steps: Optional[str] = None
    expected_result: Optional[str] = None
    target_package: Optional[str] = None
    target_app_name: Optional[str] = None
    tags: Optional[List[str]] = None
    category: Optional[str] = None


class TestCaseResponse(TestCaseBase):
    """测试用例响应"""
    id: int
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


# ==================== 任务相关 ====================

class TaskBase(BaseModel):
    device_id: str
    test_case_id: int
    priority: int = 5


class TaskCreate(BaseModel):
    """创建任务"""
    device_id: str
    test_case_id: int
    priority: int = 5


class TaskResponse(BaseModel):
    """任务响应"""
    id: int
    task_id: str
    device_id: str
    test_case_id: int
    status: str
    priority: int
    created_at: datetime
    started_at: Optional[datetime]
    completed_at: Optional[datetime]
    result_summary: Optional[str]
    success_rate: Optional[float]
    
    class Config:
        from_attributes = True


class TaskDetailResponse(TaskResponse):
    """任务详情"""
    device: DeviceResponse
    test_case: TestCaseResponse


class TaskListResponse(BaseModel):
    tasks: List[TaskResponse]
    total: int


# ==================== 任务步骤相关 ====================

class TaskStepResponse(BaseModel):
    """任务步骤响应"""
    id: int
    step_number: int
    action: str
    target: str
    params: Dict[str, Any]
    status: str
    result: Optional[str]
    screenshot_path: Optional[str]
    ai_thinking: Optional[str]
    created_at: datetime
    
    class Config:
        from_attributes = True


# ==================== WebSocket 消息 ====================

class WSMessageType:
    """WebSocket 消息类型"""
    HEARTBEAT = "heartbeat"
    HEARTBEAT_ACK = "heartbeat_ack"
    DEVICE_STATUS = "device_status"
    TASK_ASSIGN = "task_assign"
    TASK_ACCEPT = "task_accept"
    TASK_REJECT = "task_reject"
    TASK_START = "task_start"
    TASK_STEP = "task_step"
    TASK_COMPLETE = "task_complete"
    TASK_FAILED = "task_failed"
    AI_CONFIG = "ai_config"
    ERROR = "error"


class WSMessage(BaseModel):
    """WebSocket 消息"""
    type: str
    data: Dict[str, Any] = Field(default_factory=dict)
    timestamp: datetime = Field(default_factory=datetime.utcnow)


class TaskAssignMessage(BaseModel):
    """任务分配消息"""
    task_id: str
    test_case_id: int
    test_case_name: str
    test_steps: str
    target_package: Optional[str]
    target_app_name: Optional[str]
    ai_config: Dict[str, Any]


class TaskStepReport(BaseModel):
    """任务步骤上报"""
    task_id: str
    step_number: int
    action: Optional[str] = None
    target: Optional[str] = None
    status: str
    result: Optional[str] = None
    screenshot_base64: Optional[str] = None
    ai_thinking: Optional[str] = None


class TaskCompleteReport(BaseModel):
    """任务完成上报"""
    task_id: str
    status: str  # completed / failed
    summary: str
    total_steps: int
    passed_steps: int
    failed_steps: int


# ==================== AI 配置相关 ====================

class AIConfigBase(BaseModel):
    name: str
    provider: str
    model_name: str
    temperature: float = 0.7
    max_tokens: int = 2000
    system_prompt: Optional[str] = None


class AIConfigCreate(AIConfigBase):
    api_key: Optional[str] = None
    base_url: Optional[str] = None


class AIConfigResponse(AIConfigBase):
    id: int
    is_default: bool
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


class AIConfigForDevice(BaseModel):
    """下发给设备的 AI 配置"""
    provider: str
    model_name: str
    api_key: Optional[str] = None
    base_url: Optional[str] = None
    temperature: float
    max_tokens: int
    system_prompt: Optional[str] = None
