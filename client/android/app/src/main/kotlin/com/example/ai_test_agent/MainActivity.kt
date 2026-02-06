package com.example.ai_test_agent

import android.content.Intent
import android.provider.Settings
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity - Flutter 主活动
 * 处理与无障碍服务的通信
 */
class MainActivity: FlutterActivity() {
    private val METHOD_CHANNEL = "ai_test_agent/accessibility"
    private val EVENT_CHANNEL = "ai_test_agent/events"
    
    private var eventSink: EventChannel.EventSink? = null
    
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Method Channel - 方法调用
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                handleMethodCall(call, result)
            }
        
        // Event Channel - 事件流
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }
                
                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }
    
    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // 检查无障碍服务是否启用
            "isAccessibilityEnabled" -> {
                val enabled = AutomationAccessibilityService.isServiceEnabled()
                result.success(enabled)
            }
            
            // 打开无障碍服务设置
            "openAccessibilitySettings" -> {
                val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                startActivity(intent)
                result.success(true)
            }
            
            // 点击元素
            "clickElement" -> {
                val text = call.argument<String>("text")
                val resourceId = call.argument<String>("resourceId")
                val contentDescription = call.argument<String>("contentDescription")
                
                val success = AutomationAccessibilityService.instance?.clickElement(
                    text, resourceId, contentDescription
                ) ?: false
                result.success(success)
            }
            
            // 输入文本
            "inputText" -> {
                val resourceId = call.argument<String>("resourceId")
                val text = call.argument<String>("text") ?: ""
                
                val success = AutomationAccessibilityService.instance?.inputText(
                    resourceId, text
                ) ?: false
                result.success(success)
            }
            
            // 滑动
            "swipe" -> {
                val direction = call.argument<String>("direction") ?: "up"
                val distance = call.argument<Int>("distance") ?: 500
                
                val success = AutomationAccessibilityService.instance?.swipe(
                    direction, distance
                ) ?: false
                result.success(success)
            }
            
            // 返回
            "pressBack" -> {
                val success = AutomationAccessibilityService.instance?.pressBack() ?: false
                result.success(success)
            }
            
            // Home
            "pressHome" -> {
                val success = AutomationAccessibilityService.instance?.pressHome() ?: false
                result.success(success)
            }
            
            // 最近任务
            "pressRecent" -> {
                val success = AutomationAccessibilityService.instance?.pressRecent() ?: false
                result.success(success)
            }
            
            // 获取所有元素
            "getAllElements" -> {
                val elements = AutomationAccessibilityService.instance?.getAllElements()
                result.success(elements)
            }
            
            // 检查元素是否存在
            "checkElementExists" -> {
                val text = call.argument<String>("text")
                val exists = AutomationAccessibilityService.instance?.checkElementExists(text) ?: false
                result.success(exists)
            }
            
            // 启动应用
            "launchApp" -> {
                val packageName = call.argument<String>("packageName") ?: ""
                val success = launchApp(packageName)
                result.success(success)
            }
            
            // 获取当前窗口包名
            "getCurrentPackage" -> {
                val packageName = AutomationAccessibilityService.instance?.
                    rootInActiveWindow?.packageName?.toString()
                result.success(packageName)
            }
            
            else -> result.notImplemented()
        }
    }
    
    private fun launchApp(packageName: String): Boolean {
        return try {
            val intent = packageManager.getLaunchIntentForPackage(packageName)
            intent?.let {
                it.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(it)
                true
            } ?: false
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }
}
