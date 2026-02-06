"""
WebSocket 连接管理器
管理设备连接、心跳检测、消息分发
"""
import asyncio
import json
import uuid
from datetime import datetime, timedelta
from typing import Dict, Optional

from fastapi import WebSocket

from app.core.config import get_settings
from app.schemas.schemas import WSMessage, WSMessageType

settings = get_settings()


class ConnectionManager:
    """WebSocket 连接管理器"""
    
    def __init__(self):
        # device_id -> WebSocket
        self.active_connections: Dict[str, WebSocket] = {}
        # device_id -> 最后心跳时间
        self.last_heartbeat: Dict[str, datetime] = {}
        # device_id -> 设备信息
        self.device_info: Dict[str, dict] = {}
        
    async def connect(self, device_id: str, websocket: WebSocket):
        """设备连接"""
        await websocket.accept()
        self.active_connections[device_id] = websocket
        self.last_heartbeat[device_id] = datetime.utcnow()
        print(f"[WebSocket] 设备 {device_id} 已连接")
        
    def disconnect(self, device_id: str):
        """设备断开"""
        if device_id in self.active_connections:
            del self.active_connections[device_id]
        if device_id in self.last_heartbeat:
            del self.last_heartbeat[device_id]
        if device_id in self.device_info:
            del self.device_info[device_id]
        print(f"[WebSocket] 设备 {device_id} 已断开")
        
    def is_connected(self, device_id: str) -> bool:
        """检查设备是否在线"""
        return device_id in self.active_connections
    
    def get_online_devices(self) -> list:
        """获取在线设备列表"""
        return list(self.active_connections.keys())
    
    async def send_message(self, device_id: str, message: WSMessage):
        """向指定设备发送消息"""
        if device_id in self.active_connections:
            websocket = self.active_connections[device_id]
            await websocket.send_json(message.model_dump())
            return True
        return False
    
    async def broadcast(self, message: WSMessage, exclude: Optional[str] = None):
        """广播消息给所有设备"""
        for device_id, websocket in self.active_connections.items():
            if exclude and device_id == exclude:
                continue
            await websocket.send_json(message.model_dump())
    
    def update_heartbeat(self, device_id: str):
        """更新心跳时间"""
        self.last_heartbeat[device_id] = datetime.utcnow()
        
    def is_device_offline(self, device_id: str) -> bool:
        """检查设备是否已离线（超过5分钟无心跳）"""
        if device_id not in self.last_heartbeat:
            return True
        
        last = self.last_heartbeat[device_id]
        timeout = timedelta(seconds=settings.WS_OFFLINE_TIMEOUT)
        
        return datetime.utcnow() - last > timeout
    
    def get_offline_devices(self) -> list:
        """获取已离线的设备列表"""
        offline = []
        for device_id in list(self.active_connections.keys()):
            if self.is_device_offline(device_id):
                offline.append(device_id)
        return offline


# 全局连接管理器实例
manager = ConnectionManager()


async def heartbeat_checker():
    """心跳检测任务 - 定期检查设备是否离线"""
    while True:
        await asyncio.sleep(30)  # 每30秒检查一次
        
        offline_devices = manager.get_offline_devices()
        for device_id in offline_devices:
            print(f"[Heartbeat] 设备 {device_id} 已离线")
            # 关闭连接
            if device_id in manager.active_connections:
                websocket = manager.active_connections[device_id]
                try:
                    await websocket.close()
                except:
                    pass
            manager.disconnect(device_id)
