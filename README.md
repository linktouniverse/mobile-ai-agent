# AI 自动化测试平台

一个基于 Flutter + Python 的移动端 AI Agent 自动化测试系统。

## 系统架构

```
┌─────────────────┐      WebSocket/HTTP      ┌─────────────────────────┐
│   服务端 (Python) │  ◄────────────────────►  │   客户端 (Flutter)       │
│   FastAPI       │      心跳: 10s            │   Android/iOS           │
└────────┬────────┘      超时: 5min          └──────────┬──────────────┘
         │                                               │
         ▼                                               ▼
┌─────────────────┐                          ┌─────────────────────────┐
│  PostgreSQL     │                          │   被测 App              │
│  Redis          │                          │   (通过无障碍服务操作)    │
└─────────────────┘                          └─────────────────────────┘
```

## 核心功能

1. **设备管理** - 在线设备监控、状态管理
2. **任务管理** - 自然语言测试用例、任务队列
3. **AI 分析** - 大模型解析测试步骤、生成操作指令
4. **自动化执行** - 操作手机界面、截图、断言
5. **报告生成** - 测试报告、日志、截图归档

## 目录结构

```
ai_test_platform/
├── server/                 # Python 服务端
│   ├── app/
│   │   ├── api/           # API 路由 (devices/tasks/test-cases/websocket)
│   │   ├── core/          # 核心配置 (config/database)
│   │   ├── models/        # 数据库模型 (SQLAlchemy)
│   │   ├── schemas/       # Pydantic 模型
│   │   ├── services/      # 业务逻辑
│   │   └── websocket/     # WebSocket 连接管理
│   ├── requirements.txt
│   └── alembic/           # 数据库迁移 (待添加)
├── client/                # Flutter 客户端
│   ├── lib/
│   │   ├── api/           # REST API 客户端
│   │   ├── models/        # 数据模型 (Freezed)
│   │   ├── services/      # 业务服务 (WebSocket/AI/Automation)
│   │   ├── providers/     # Riverpod 状态管理
│   │   └── ui/            # 界面 (Material 3)
│   └── android/           # Android 原生 (无障碍服务)
└── README.md
```

## 快速开始

### 环境要求

- Python 3.11+
- Flutter 3.16+
- PostgreSQL 14+
- Android Studio (用于 Android 构建)

### 服务端

```bash
cd server

# 创建虚拟环境
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# 安装依赖
pip install -r requirements.txt

# 配置环境变量 (可选，也可在 .env 文件中设置)
export DATABASE_URL="postgresql://user:pass@localhost:5432/ai_test_platform"
export OPENAI_API_KEY="your-api-key"

# 启动服务
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

服务端启动后访问: http://localhost:8000/docs 查看 API 文档

### 客户端

```bash
cd client

# 安装依赖
flutter pub get

# 生成代码 (Freezed/Riverpod)
flutter pub run build_runner build --delete-conflicting-outputs

# 运行 (需要连接 Android 设备)
flutter run
```

**首次使用:**
1. 安装应用后，打开设置页
2. 开启 "AI 测试 Agent 无障碍服务"
3. 配置服务器地址
4. 返回首页查看设备 ID，在服务端创建设备和任务

## 使用流程

### 1. 创建设备
客户端启动后会自动生成设备 ID 并尝试连接服务端。

### 2. 创建测试用例
```bash
curl -X POST http://localhost:8000/test-cases \
  -H "Content-Type: application/json" \
  -d '{
    "name": "登录测试",
    "test_steps": "1. 打开登录页面\n2. 输入用户名 test\n3. 输入密码 123456\n4. 点击登录按钮\n5. 验证是否跳转到首页",
    "target_package": "com.example.app",
    "target_app_name": "示例应用"
  }'
```

### 3. 创建并执行任务
```bash
# 创建任务
curl -X POST http://localhost:8000/tasks \
  -H "Content-Type: application/json" \
  -d '{
    "device_id": "YOUR_DEVICE_ID",
    "test_case_id": 1,
    "priority": 1
  }'

# 任务会自动推送到客户端，或手动触发执行
```

### 4. 查看结果
- 客户端: 在 "任务" 页查看执行进度
- 服务端: 调用 GET /tasks/{task_id} 获取详情

## 技术栈

| 层级 | 技术 |
|------|------|
| **服务端** | Python 3.11+, FastAPI, SQLAlchemy 2.0, PostgreSQL, Redis, WebSocket |
| **客户端** | Flutter 3.16+, Dart 3, Riverpod, Dio, Freezed |
| **Android** | Kotlin, AccessibilityService, MethodChannel |
| **AI** | OpenAI API (GPT-4/GPT-4V), 可配置其他提供商 |

## 配置说明

### 服务端 (.env)
```env
DATABASE_URL=postgresql://user:pass@localhost:5432/ai_test_platform
REDIS_URL=redis://localhost:6379/0
OPENAI_API_KEY=sk-...
OPENAI_BASE_URL=https://api.openai.com/v1  # 可选，用于第三方代理
DEFAULT_AI_MODEL=gpt-4
WS_HEARTBEAT_INTERVAL=10
WS_OFFLINE_TIMEOUT=300
```

### 客户端
在设置页配置:
- WebSocket 地址: `ws://YOUR_SERVER:8000`
- API 地址: `http://YOUR_SERVER:8000`

## 开发计划

- [x] 核心架构搭建
- [x] WebSocket 实时通信
- [x] AI 测试用例分析
- [x] Android 无障碍服务
- [x] RESTful API
- [ ] iOS 支持 (需要 XCUITest)
- [ ] 测试报告生成 (PDF/HTML)
- [ ] 截图对比功能
- [ ] 定时任务调度

## License

MIT
