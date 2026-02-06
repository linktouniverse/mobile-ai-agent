"""
WebSocket 路由 - 设备连接和实时通信
"""
import json

from fastapi import APIRouter, Depends, WebSocket, WebSocketDisconnect
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.schemas import (
    WSMessage,
    WSMessageType,
    TaskAssignMessage,
    TaskCompleteReport,
    TaskStepReport,
)
from app.services.ai_service import AIConfigService
from app.services.device_service import DeviceService
from app.services.task_service import TaskService
from app.services.task_step_service import TaskStepService
from app.websocket.manager import manager

router = APIRouter()


@router.websocket("/ws/device/{device_id}")
async def device_websocket(websocket: WebSocket, device_id: str, db: Session = Depends(get_db)):
    """设备 WebSocket 连接"""
    await manager.connect(device_id, websocket)
    
    # 更新设备状态为在线
    DeviceService.update_heartbeat(db, device_id)
    
    try:
        while True:
            # 接收消息
            data = await websocket.receive_text()
            message = json.loads(data)
            msg_type = message.get("type")
            msg_data = message.get("data", {})
            
            print(f"[WebSocket] 收到消息 [{device_id}]: {msg_type}")
            
            # 处理心跳
            if msg_type == WSMessageType.HEARTBEAT:
                manager.update_heartbeat(device_id)
                DeviceService.update_heartbeat(db, device_id)
                
                # 发送心跳确认
                await manager.send_message(
                    device_id,
                    WSMessage(type=WSMessageType.HEARTBEAT_ACK, data={"timestamp": message.get("timestamp")})
                )
            
            # 设备注册
            elif msg_type == "register":
                from app.schemas.schemas import DeviceRegister
                device_data = DeviceRegister(
                    device_id=device_id,
                    device_name=msg_data.get("device_name"),
                    platform=msg_data.get("platform"),
                    os_version=msg_data.get("os_version"),
                    app_version=msg_data.get("app_version")
                )
                DeviceService.register_device(db, device_data)
                
                # 发送 AI 配置
                ai_config = AIConfigService.get_ai_config_for_device(device_id)
                await manager.send_message(
                    device_id,
                    WSMessage(type=WSMessageType.AI_CONFIG, data=ai_config)
                )
            
            # 任务接受确认
            elif msg_type == WSMessageType.TASK_ACCEPT:
                task_id = msg_data.get("task_id")
                TaskService.start_task(db, task_id)
                DeviceService.set_device_busy(db, device_id)
            
            # 任务拒绝
            elif msg_type == WSMessageType.TASK_REJECT:
                task_id = msg_data.get("task_id")
                reason = msg_data.get("reason", "未知原因")
                print(f"[Task] 任务 {task_id} 被拒绝: {reason}")
            
            # 任务步骤上报
            elif msg_type == WSMessageType.TASK_STEP:
                step_data = TaskStepReport(**msg_data)
                print(f"[Task] 步骤 {step_data.step_number}: {step_data.action} - {step_data.status}")
                
                # 保存步骤记录到数据库
                try:
                    TaskStepService.update_step_status(
                        db=db,
                        task_id=step_data.task_id,
                        step_number=step_data.step_number,
                        status=step_data.status,
                        action=step_data.action,
                        target=step_data.target,
                        result=step_data.result,
                        ai_thinking=step_data.ai_thinking,
                    )
                except Exception as e:
                    print(f"[Task] 保存步骤记录失败: {e}")
            
            # 任务完成上报
            elif msg_type == WSMessageType.TASK_COMPLETE or msg_type == WSMessageType.TASK_FAILED:
                report = TaskCompleteReport(**msg_data)
                TaskService.complete_task(
                    db,
                    report.task_id,
                    "completed" if msg_type == WSMessageType.TASK_COMPLETE else "failed",
                    report.summary,
                    report.passed_steps / report.total_steps if report.total_steps > 0 else 0
                )
                DeviceService.set_device_online(db, device_id)
                print(f"[Task] 任务 {report.task_id} 完成: {report.status}")
            
            else:
                print(f"[WebSocket] 未知消息类型: {msg_type}")
                
    except WebSocketDisconnect:
        print(f"[WebSocket] 设备 {device_id} 断开连接")
    except Exception as e:
        print(f"[WebSocket] 错误 [{device_id}]: {e}")
    finally:
        manager.disconnect(device_id)
        DeviceService.set_device_offline(db, device_id)


@router.post("/ws/send-task/{device_id}")
async def send_task_to_device(device_id: str, task: TaskAssignMessage, db: Session = Depends(get_db)):
    """向设备发送任务 (HTTP 接口触发)"""
    if not manager.is_connected(device_id):
        return {"success": False, "message": "设备不在线"}
    
    # 获取 AI 配置
    ai_config = AIConfigService.get_ai_config_for_device(device_id)
    
    message = WSMessage(
        type=WSMessageType.TASK_ASSIGN,
        data={
            "task_id": task.task_id,
            "test_case_id": task.test_case_id,
            "test_case_name": task.test_case_name,
            "test_steps": task.test_steps,
            "target_package": task.target_package,
            "target_app_name": task.target_app_name,
            "ai_config": ai_config
        }
    )
    
    success = await manager.send_message(device_id, message)
    
    if success:
        # 更新任务状态为运行中
        TaskService.start_task(db, task.task_id)
        DeviceService.set_device_busy(db, device_id)
    
    return {"success": success, "message": "任务已发送" if success else "发送失败"}


@router.get("/ws/online-devices")
async def get_online_devices():
    """获取在线设备列表"""
    devices = manager.get_online_devices()
    return {"devices": devices, "count": len(devices)}
