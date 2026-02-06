"""
AI 服务 - 大模型调用
"""
from typing import AsyncGenerator, Optional

import httpx
import openai

from app.core.config import get_settings

settings = get_settings()


class AIService:
    """AI 服务"""
    
    # 默认的系统提示词 - 用于测试用例分析
    DEFAULT_SYSTEM_PROMPT = """你是一个移动端自动化测试专家。你的任务是将自然语言描述的测试用例转换为结构化的操作指令。

请分析用户提供的测试步骤，并生成以下格式的 JSON 数组:
[
  {
    "action": "操作类型",  // click, input, swipe, wait, assert, launch, back, etc.
    "target": "操作目标描述", // 如 "登录按钮", "用户名输入框"
    "params": {  // 操作参数
      // 根据 action 不同而变化
    },
    "expectation": "期望结果描述"
  }
]

操作类型说明:
- launch: 启动应用, params: {"package": "com.example.app"}
- click: 点击元素, params: {"text": "按钮文字"} 或 {"resource_id": "id"}
- input: 输入文字, params: {"text": "输入内容", "resource_id": "输入框id"}
- swipe: 滑动, params: {"direction": "up/down/left/right", "distance": 500}
- wait: 等待, params: {"seconds": 2}
- assert: 断言, params: {"condition": "元素存在", "text": "期望文字"}
- back: 返回
- screenshot: 截图

请确保:
1. 步骤清晰、可执行
2. 包含必要的等待时间
3. 关键步骤后有断言验证
4. 操作顺序符合用户描述的测试流程

只返回 JSON 数组，不要其他解释。"""
    
    def __init__(self, api_key: Optional[str] = None, base_url: Optional[str] = None, model: str = None):
        self.api_key = api_key or settings.OPENAI_API_KEY
        self.base_url = base_url or settings.OPENAI_BASE_URL
        self.model = model or settings.DEFAULT_AI_MODEL
        
        self.client = openai.AsyncOpenAI(
            api_key=self.api_key,
            base_url=self.base_url
        )
    
    async def analyze_test_case(
        self,
        test_steps: str,
        target_package: Optional[str] = None,
        target_app_name: Optional[str] = None,
        system_prompt: Optional[str] = None
    ) -> str:
        """分析测试用例，生成操作指令"""
        
        prompt = f"""请分析以下测试用例并生成操作指令:

测试应用: {target_app_name or "未知"}
应用包名: {target_package or "未知"}

测试步骤:
{test_steps}

请生成对应的操作指令 JSON 数组。"""
        
        try:
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {"role": "system", "content": system_prompt or self.DEFAULT_SYSTEM_PROMPT},
                    {"role": "user", "content": prompt}
                ],
                temperature=0.3,
                max_tokens=2000
            )
            
            return response.choices[0].message.content
        except Exception as e:
            print(f"[AI Service] Error: {e}")
            raise
    
    async def analyze_screenshot(
        self,
        screenshot_base64: str,
        instruction: str
    ) -> str:
        """分析截图，决定下一步操作 (Vision API)"""
        
        try:
            response = await self.client.chat.completions.create(
                model="gpt-4-vision-preview",
                messages=[
                    {
                        "role": "system",
                        "content": "你是一个移动端 UI 测试助手。请分析截图并决定下一步操作。返回 JSON 格式: {\"action\": \"...\", \"target\": \"...\", \"reason\": \"...\"}"
                    },
                    {
                        "role": "user",
                        "content": [
                            {"type": "text", "text": f"任务: {instruction}"},
                            {
                                "type": "image_url",
                                "image_url": {
                                    "url": f"data:image/png;base64,{screenshot_base64}"
                                }
                            }
                        ]
                    }
                ],
                max_tokens=1000
            )
            
            return response.choices[0].message.content
        except Exception as e:
            print(f"[AI Service Vision] Error: {e}")
            raise
    
    async def generate_test_report(
        self,
        test_case_name: str,
        steps_data: list,
        overall_success: bool
    ) -> str:
        """生成测试报告总结"""
        
        prompt = f"""请根据以下测试执行数据生成测试报告总结:

测试用例: {test_case_name}
总体结果: {"通过" if overall_success else "失败"}

执行步骤:
"""
        for step in steps_data:
            prompt += f"\n步骤 {step.get('step_number')}: {step.get('action')} - {step.get('status')}"
            if step.get('result'):
                prompt += f"\n  结果: {step.get('result')}"
        
        prompt += "\n\n请生成一段简洁的测试报告总结，包括:\n1. 测试执行情况\n2. 发现的问题\n3. 建议"
        
        try:
            response = await self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {"role": "system", "content": "你是一个专业的测试报告撰写专家。"},
                    {"role": "user", "content": prompt}
                ],
                temperature=0.5,
                max_tokens=1000
            )
            
            return response.choices[0].message.content
        except Exception as e:
            print(f"[AI Service Report] Error: {e}")
            return "报告生成失败"


class AIConfigService:
    """AI 配置服务"""
    
    @staticmethod
    def get_ai_config_for_device(device_id: str) -> dict:
        """获取设备应使用的 AI 配置"""
        # 这里可以从数据库读取配置，目前返回默认配置
        return {
            "provider": "openai",
            "model_name": settings.DEFAULT_AI_MODEL,
            "api_key": settings.OPENAI_API_KEY,
            "base_url": settings.OPENAI_BASE_URL,
            "temperature": 0.3,
            "max_tokens": 2000,
            "system_prompt": AIService.DEFAULT_SYSTEM_PROMPT
        }
