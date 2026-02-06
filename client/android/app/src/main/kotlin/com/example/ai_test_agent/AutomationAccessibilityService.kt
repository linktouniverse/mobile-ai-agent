package com.example.ai_test_agent

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.accessibilityservice.GestureDescription
import android.content.Intent
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * 自动化测试无障碍服务
 * 用于操作被测应用的界面元素
 */
class AutomationAccessibilityService : AccessibilityService() {
    
    companion object {
        const val TAG = "AutomationService"
        const val CHANNEL = "ai_test_agent/accessibility"
        
        var instance: AutomationAccessibilityService? = null
        
        fun isServiceEnabled(): Boolean {
            return instance != null
        }
    }
    
    private var methodChannel: MethodChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    
    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.i(TAG, "Accessibility service connected")
        
        // 配置服务
        serviceInfo = serviceInfo.apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                    AccessibilityEvent.TYPE_VIEW_CLICKED or
                    AccessibilityEvent.TYPE_VIEW_FOCUSED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS or
                    AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                    AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
            notificationTimeout = 100
        }
    }
    
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event?.let {
            val eventData = mapOf(
                "type" to event.eventType,
                "packageName" to event.packageName?.toString(),
                "className" to event.className?.toString(),
                "text" to event.text?.toString()
            )
            eventSink?.success(eventData)
        }
    }
    
    override fun onInterrupt() {
        Log.w(TAG, "Accessibility service interrupted")
    }
    
    override fun onUnbind(intent: Intent?): Boolean {
        instance = null
        Log.i(TAG, "Accessibility service disconnected")
        return super.onUnbind(intent)
    }
    
    /**
     * 查找元素
     */
    fun findElement(text: String?, resourceId: String?, contentDescription: String?): AccessibilityNodeInfo? {
        val rootNode = rootInActiveWindow ?: return null
        
        return when {
            !text.isNullOrEmpty() -> findNodeByText(rootNode, text)
            !resourceId.isNullOrEmpty() -> rootNode.findAccessibilityNodeInfosByViewId(resourceId)?.firstOrNull()
            !contentDescription.isNullOrEmpty() -> findNodeByDescription(rootNode, contentDescription)
            else -> null
        }
    }
    
    /**
     * 点击元素
     */
    fun clickElement(text: String?, resourceId: String?, contentDescription: String?): Boolean {
        val node = findElement(text, resourceId, contentDescription)
        return node?.let {
            if (it.isClickable) {
                it.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            } else {
                // 如果元素本身不可点击，尝试点击其父元素
                clickParent(it)
            }
        } ?: false
    }
    
    /**
     * 长按元素
     */
    fun longPressElement(text: String?, resourceId: String?): Boolean {
        val node = findElement(text, resourceId, null) ?: return false
        return node.performAction(AccessibilityNodeInfo.ACTION_LONG_CLICK)
    }
    
    /**
     * 输入文本
     */
    fun inputText(resourceId: String?, text: String): Boolean {
        val node = findElement(null, resourceId, null) ?: return false
        
        if (!node.isEditable) return false
        
        val arguments = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        
        return node.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, arguments)
    }
    
    /**
     * 滑动操作
     */
    fun swipe(direction: String, distance: Int): Boolean {
        val displayMetrics = resources.displayMetrics
        val screenWidth = displayMetrics.widthPixels
        val screenHeight = displayMetrics.heightPixels
        
        val startX = screenWidth / 2f
        val startY = screenHeight / 2f
        
        val (endX, endY) = when (direction.lowercase()) {
            "up" -> Pair(startX, startY - distance)
            "down" -> Pair(startX, startY + distance)
            "left" -> Pair(startX - distance, startY)
            "right" -> Pair(startX + distance, startY)
            else -> Pair(startX, startY - distance)
        }
        
        return performSwipe(startX, startY, endX, endY)
    }
    
    /**
     * 执行滑动手势
     */
    private fun performSwipe(startX: Float, startY: Float, endX: Float, endY: Float): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return false
        }
        
        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }
        
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 300))
            .build()
        
        return dispatchGesture(gesture, null, null)
    }
    
    /**
     * 返回操作
     */
    fun pressBack(): Boolean {
        return performGlobalAction(GLOBAL_ACTION_BACK)
    }
    
    /**
     * Home 键
     */
    fun pressHome(): Boolean {
        return performGlobalAction(GLOBAL_ACTION_HOME)
    }
    
    /**
     * 最近任务
     */
    fun pressRecent(): Boolean {
        return performGlobalAction(GLOBAL_ACTION_RECENTS)
    }
    
    /**
     * 点击父元素
     */
    private fun clickParent(node: AccessibilityNodeInfo): Boolean {
        var parent = node.parent
        while (parent != null) {
            if (parent.isClickable) {
                return parent.performAction(AccessibilityNodeInfo.ACTION_CLICK)
            }
            parent = parent.parent
        }
        return false
    }
    
    /**
     * 根据文本查找节点
     */
    private fun findNodeByText(root: AccessibilityNodeInfo, text: String): AccessibilityNodeInfo? {
        val nodes = root.findAccessibilityNodeInfosByText(text)
        return nodes.firstOrNull()?.let {
            if (it.text?.toString() == text) it else null
        }
    }
    
    /**
     * 根据描述查找节点
     */
    private fun findNodeByDescription(root: AccessibilityNodeInfo, description: String): AccessibilityNodeInfo? {
        val nodes = mutableListOf<AccessibilityNodeInfo>()
        findNodesByDescriptionRecursive(root, description, nodes)
        return nodes.firstOrNull()
    }
    
    private fun findNodesByDescriptionRecursive(
        node: AccessibilityNodeInfo,
        description: String,
        result: MutableList<AccessibilityNodeInfo>
    ) {
        if (node.contentDescription?.toString() == description) {
            result.add(node)
        }
        
        for (i in 0 until node.childCount) {
            node.getChild(i)?.let {
                findNodesByDescriptionRecursive(it, description, result)
            }
        }
    }
    
    /**
     * 获取当前页面所有元素
     */
    fun getAllElements(): List<Map<String, Any?>> {
        val rootNode = rootInActiveWindow ?: return emptyList()
        val elements = mutableListOf<Map<String, Any?>>()
        getAllElementsRecursive(rootNode, elements)
        return elements
    }
    
    private fun getAllElementsRecursive(
        node: AccessibilityNodeInfo,
        result: MutableList<Map<String, Any?>>
    ) {
        val bounds = Rect()
        node.getBoundsInScreen(bounds)
        
        val element = mapOf(
            "text" to node.text?.toString(),
            "resourceId" to node.viewIdResourceName,
            "contentDescription" to node.contentDescription?.toString(),
            "className" to node.className?.toString(),
            "packageName" to node.packageName?.toString(),
            "isClickable" to node.isClickable,
            "isEditable" to node.isEditable,
            "isVisible" to node.isVisibleToUser,
            "bounds" to mapOf(
                "left" to bounds.left,
                "top" to bounds.top,
                "right" to bounds.right,
                "bottom" to bounds.bottom
            )
        )
        
        result.add(element)
        
        for (i in 0 until node.childCount) {
            node.getChild(i)?.let {
                getAllElementsRecursive(it, result)
            }
        }
    }
    
    /**
     * 检查元素是否存在
     */
    fun checkElementExists(text: String?): Boolean {
        return text?.let { findElement(it, null, null) != null } ?: false
    }
}
