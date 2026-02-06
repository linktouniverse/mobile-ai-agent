"""
核心配置模块
"""
from functools import lru_cache
from typing import List, Optional

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """应用配置"""
    
    # 基础配置
    APP_NAME: str = "AI Test Platform"
    DEBUG: bool = True
    VERSION: str = "1.0.0"
    
    # 数据库
    DATABASE_URL: str = "postgresql://postgres:postgres@localhost:5432/ai_test_platform"
    
    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"
    
    # WebSocket
    WS_HEARTBEAT_INTERVAL: int = 10  # 客户端心跳间隔(秒)
    WS_OFFLINE_TIMEOUT: int = 300    # 离线判定时间(秒)
    
    # AI 模型配置
    OPENAI_API_KEY: Optional[str] = None
    OPENAI_BASE_URL: Optional[str] = None
    DEFAULT_AI_MODEL: str = "gpt-4"
    
    # 安全
    SECRET_KEY: str = "your-secret-key-change-in-production"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24  # 1天
    
    # CORS
    ALLOWED_ORIGINS: List[str] = ["*"]
    
    # 测试报告
    REPORT_STORAGE_PATH: str = "./storage/reports"
    SCREENSHOT_STORAGE_PATH: str = "./storage/screenshots"
    
    class Config:
        env_file = ".env"
        case_sensitive = True


@lru_cache()
def get_settings() -> Settings:
    return Settings()
