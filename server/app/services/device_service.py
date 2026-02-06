"""
设备管理服务
"""
from datetime import datetime
from typing import List, Optional

from sqlalchemy.orm import Session

from app.models.models import Device, DeviceStatus
from app.schemas.schemas import DeviceHeartbeat, DeviceRegister


class DeviceService:
    """设备服务"""
    
    @staticmethod
    def register_device(db: Session, device_data: DeviceRegister) -> Device:
        """注册新设备"""
        device = db.query(Device).filter(Device.device_id == device_data.device_id).first()
        
        if device:
            # 更新现有设备
            device.device_name = device_data.device_name or device.device_name
            device.platform = device_data.platform or device.platform
            device.os_version = device_data.os_version or device.os_version
            device.app_version = device_data.app_version or device.app_version
            device.status = DeviceStatus.ONLINE
            device.last_heartbeat = datetime.utcnow()
        else:
            # 创建设备
            device = Device(
                device_id=device_data.device_id,
                device_name=device_data.device_name,
                platform=device_data.platform,
                os_version=device_data.os_version,
                app_version=device_data.app_version,
                status=DeviceStatus.ONLINE,
                last_heartbeat=datetime.utcnow()
            )
            db.add(device)
        
        db.commit()
        db.refresh(device)
        return device
    
    @staticmethod
    def update_heartbeat(db: Session, device_id: str) -> Optional[Device]:
        """更新设备心跳"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            device.last_heartbeat = datetime.utcnow()
            if device.status == DeviceStatus.OFFLINE:
                device.status = DeviceStatus.ONLINE
            db.commit()
            db.refresh(device)
        return device
    
    @staticmethod
    def set_device_offline(db: Session, device_id: str):
        """设置设备离线"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            device.status = DeviceStatus.OFFLINE
            db.commit()
    
    @staticmethod
    def set_device_busy(db: Session, device_id: str):
        """设置设备忙碌"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            device.status = DeviceStatus.BUSY
            db.commit()
    
    @staticmethod
    def set_device_online(db: Session, device_id: str):
        """设置设备在线"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            device.status = DeviceStatus.ONLINE
            db.commit()
    
    @staticmethod
    def get_device(db: Session, device_id: str) -> Optional[Device]:
        """获取设备信息"""
        return db.query(Device).filter(Device.device_id == device_id).first()
    
    @staticmethod
    def get_devices(
        db: Session,
        status: Optional[str] = None,
        platform: Optional[str] = None,
        skip: int = 0,
        limit: int = 100
    ) -> tuple[List[Device], int]:
        """获取设备列表"""
        query = db.query(Device)
        
        if status:
            query = query.filter(Device.status == status)
        if platform:
            query = query.filter(Device.platform == platform)
        
        total = query.count()
        devices = query.offset(skip).limit(limit).all()
        
        return devices, total
    
    @staticmethod
    def update_ai_config(db: Session, device_id: str, ai_model: str, ai_config: dict):
        """更新设备 AI 配置"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            device.ai_model = ai_model
            device.ai_config = ai_config
            db.commit()
            db.refresh(device)
        return device
    
    @staticmethod
    def delete_device(db: Session, device_id: str) -> bool:
        """删除设备"""
        device = db.query(Device).filter(Device.device_id == device_id).first()
        if device:
            db.delete(device)
            db.commit()
            return True
        return False
