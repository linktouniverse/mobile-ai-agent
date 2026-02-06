"""
服务端主入口
"""
import asyncio

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api import devices, tasks, test_cases, websocket
from app.core.config import get_settings
from app.core.database import engine
from app.models import models
from app.websocket.manager import heartbeat_checker

settings = get_settings()


# 创建数据库表
models.Base.metadata.create_all(bind=engine)

# 创建 FastAPI 应用
app = FastAPI(
    title=settings.APP_NAME,
    version=settings.VERSION,
    description="AI 自动化测试平台服务端",
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 注册路由
app.include_router(devices.router)
app.include_router(tasks.router)
app.include_router(test_cases.router)
app.include_router(websocket.router)


@app.on_event("startup")
async def startup_event():
    """启动事件"""
    print(f"🚀 {settings.APP_NAME} 启动成功!")
    print(f"📡 WebSocket 路径: /ws/device/{{device_id}}")
    print(f"📝 API 文档: http://localhost:8000/docs")
    
    # 启动心跳检测任务
    asyncio.create_task(heartbeat_checker())


@app.on_event("shutdown")
async def shutdown_event():
    """关闭事件"""
    print("👋 服务端关闭")


@app.get("/")
async def root():
    """根路径"""
    return {
        "name": settings.APP_NAME,
        "version": settings.VERSION,
        "status": "running"
    }


@app.get("/health")
async def health_check():
    """健康检查"""
    return {"status": "healthy"}
