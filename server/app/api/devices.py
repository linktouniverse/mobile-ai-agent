"""
设备管理 API
"""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.schemas import DeviceListResponse, DeviceRegister, DeviceResponse
from app.services.device_service import DeviceService

router = APIRouter(prefix="/devices", tags=["devices"])


@router.get("", response_model=DeviceListResponse)
async def list_devices(
    status: Optional[str] = Query(None, description="设备状态: online/offline/busy/error"),
    platform: Optional[str] = Query(None, description="平台: android/ios"),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    db: Session = Depends(get_db)
):
    """获取设备列表"""
    devices, total = DeviceService.get_devices(db, status, platform, skip, limit)
    return DeviceListResponse(
        devices=[DeviceResponse.model_validate(d) for d in devices],
        total=total
    )


@router.get("/{device_id}", response_model=DeviceResponse)
async def get_device(device_id: str, db: Session = Depends(get_db)):
    """获取设备详情"""
    device = DeviceService.get_device(db, device_id)
    if not device:
        raise HTTPException(status_code=404, detail="设备不存在")
    return device


@router.post("/{device_id}/offline")
async def mark_device_offline(device_id: str, db: Session = Depends(get_db)):
    """手动标记设备离线"""
    DeviceService.set_device_offline(db, device_id)
    return {"message": "设备已标记为离线"}


@router.delete("/{device_id}")
async def delete_device(device_id: str, db: Session = Depends(get_db)):
    """删除设备"""
    success = DeviceService.delete_device(db, device_id)
    if not success:
        raise HTTPException(status_code=404, detail="设备不存在")
    return {"message": "设备已删除"}
