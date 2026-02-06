import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../main.dart';
import '../models/models.dart';
import 'ai_service.dart';

/// MethodChannel 用于与 Android 原生通信
const MethodChannel _platform = MethodChannel('ai_test_agent/accessibility');

/// 自动化测试执行服务
class AutomationService {
  final AIService _aiService;
  final Function(TestStep) onStepExecuted;
  final Function(String, String) onScreenshot;
  
  bool _isRunning = false;
  TestTask? _currentTask;
  final List<TestStep> _executedSteps = [];
  
  AutomationService({
    required AIService aiService,
    required this.onStepExecuted,
    required this.onScreenshot,
  }) : _aiService = aiService;
  
  bool get isRunning => _isRunning;
  TestTask? get currentTask => _currentTask;
  
  /// 开始执行任务
  Future<void> executeTask(TestTask task) async {
    if (_isRunning) {
      logger.w('Task already running');
      return;
    }
    
    _isRunning = true;
    _currentTask = task;
    _executedSteps.clear();
    
    logger.i('Starting task: ${task.testCaseName}');
    
    try {
      // 1. 使用 AI 分析测试用例
      logger.i('Analyzing test case with AI...');
      final steps = await _aiService.analyzeTestCase(task.testSteps);
      
      if (steps == null || steps.isEmpty) {
        throw Exception('Failed to analyze test case');
      }
      
      logger.i('Generated ${steps.length} steps');
      
      // 2. 启动目标应用
      await _launchApp(task.targetPackage);
      await Future.delayed(const Duration(seconds: 3));
      
      // 3. 执行每个步骤
      for (var i = 0; i < steps.length; i++) {
        if (!_isRunning) break;
        
        final step = steps[i];
        logger.i('Executing step ${i + 1}/${steps.length}: ${step.action}');
        
        final result = await _executeStep(step);
        _executedSteps.add(result);
        onStepExecuted(result);
        
        // 步骤间等待
        await Future.delayed(const Duration(seconds: 1));
      }
      
      logger.i('Task completed');
      
    } catch (e) {
      logger.e('Task execution error: $e');
    } finally {
      _isRunning = false;
    }
  }
  
  /// 执行单个步骤
  Future<TestStep> _executeStep(TestStep step) async {
    TestStep result = step;
    
    try {
      switch (step.action) {
        case 'launch':
          await _launchApp(step.params?['package'] as String?);
          result = step.copyWith(status: 'success');
          break;
          
        case 'click':
          await _clickElement(
            text: step.params?['text'] as String?,
            resourceId: step.params?['resource_id'] as String?,
            description: step.params?['description'] as String?,
          );
          result = step.copyWith(status: 'success');
          break;
          
        case 'input':
          await _inputText(
            text: step.params?['text'] as String? ?? '',
            resourceId: step.params?['resource_id'] as String?,
          );
          result = step.copyWith(status: 'success');
          break;
          
        case 'swipe':
          await _swipe(
            direction: step.params?['direction'] as String? ?? 'up',
            distance: (step.params?['distance'] as num?)?.toInt() ?? 500,
          );
          result = step.copyWith(status: 'success');
          break;
          
        case 'wait':
          final seconds = (step.params?['seconds'] as num?)?.toInt() ?? 2;
          await Future.delayed(Duration(seconds: seconds));
          result = step.copyWith(status: 'success');
          break;
          
        case 'assert':
          final success = await _assertCondition(
            condition: step.params?['condition'] as String?,
            text: step.params?['text'] as String?,
          );
          result = step.copyWith(
            status: success ? 'success' : 'failed',
            result: success ? 'Assertion passed' : 'Assertion failed',
          );
          break;
          
        case 'back':
          await _pressBack();
          result = step.copyWith(status: 'success');
          break;
          
        case 'screenshot':
          final screenshot = await _takeScreenshot();
          onScreenshot(step.stepNumber.toString(), screenshot);
          result = step.copyWith(
            status: 'success',
            screenshotPath: screenshot,
          );
          break;
          
        default:
          result = step.copyWith(
            status: 'skipped',
            result: 'Unknown action: ${step.action}',
          );
      }
    } catch (e) {
      logger.e('Step execution error: $e');
      result = step.copyWith(
        status: 'failed',
        result: 'Error: $e',
      );
    }
    
    return result;
  }
  
  /// 启动应用
  Future<void> _launchApp(String? package) async {
    if (package == null) return;
    logger.i('Launching app: $package');

    try {
      final result = await _platform.invokeMethod<bool>('launchApp', {
        'packageName': package,
      });
      logger.i('Launch app result: $result');
    } catch (e) {
      logger.e('Failed to launch app: $e');
      throw Exception('无法启动应用: $e');
    }
  }
  
  /// 点击元素
  Future<void> _clickElement({
    String? text,
    String? resourceId,
    String? description,
  }) async {
    logger.i('Clicking element: text=$text, id=$resourceId');

    try {
      final result = await _platform.invokeMethod<bool>('clickElement', {
        'text': text,
        'resourceId': resourceId,
        'contentDescription': description,
      });
      if (result != true) {
        throw Exception('点击元素失败');
      }
    } catch (e) {
      logger.e('Failed to click element: $e');
      throw Exception('点击元素失败: $e');
    }
  }
  
  /// 输入文字
  Future<void> _inputText({
    required String text,
    String? resourceId,
  }) async {
    logger.i('Inputting text: $text');

    try {
      final result = await _platform.invokeMethod<bool>('inputText', {
        'resourceId': resourceId,
        'text': text,
      });
      if (result != true) {
        throw Exception('输入文字失败');
      }
    } catch (e) {
      logger.e('Failed to input text: $e');
      throw Exception('输入文字失败: $e');
    }
  }
  
  /// 滑动
  Future<void> _swipe({
    required String direction,
    required int distance,
  }) async {
    logger.i('Swiping $direction by $distance');

    try {
      final result = await _platform.invokeMethod<bool>('swipe', {
        'direction': direction,
        'distance': distance,
      });
      if (result != true) {
        throw Exception('滑动操作失败');
      }
    } catch (e) {
      logger.e('Failed to swipe: $e');
      throw Exception('滑动失败: $e');
    }
  }
  
  /// 断言
  Future<bool> _assertCondition({
    String? condition,
    String? text,
  }) async {
    logger.i('Asserting: $condition - $text');

    try {
      if (text != null) {
        final exists = await _platform.invokeMethod<bool>('checkElementExists', {
          'text': text,
        });
        return exists ?? false;
      }
      // 其他断言类型可以扩展
      return true;
    } catch (e) {
      logger.e('Assertion error: $e');
      return false;
    }
  }
  
  /// 返回
  Future<void> _pressBack() async {
    logger.i('Pressing back');

    try {
      await _platform.invokeMethod<bool>('pressBack');
    } catch (e) {
      logger.e('Failed to press back: $e');
      throw Exception('返回操作失败: $e');
    }
  }
  
  /// 截图
  Future<String> _takeScreenshot() async {
    logger.i('Taking screenshot');
    
    try {
      // 使用 screenshot 包进行截图
      // 注意：这里截图的是 Flutter 自己的界面，要截被测应用需要原生支持
      // 简化实现：调用原生获取当前屏幕截图
      final elements = await _platform.invokeMethod<List<dynamic>>('getAllElements');
      logger.i('Page elements count: ${elements?.length ?? 0}');
      
      // 暂时返回空，后续可以接入原生截图
      return '';
    } catch (e) {
      logger.e('Screenshot error: $e');
      return '';
    }
  }
  
  /// 停止任务
  void stopTask() {
    _isRunning = false;
    logger.i('Task stopped by user');
  }
  
  /// 获取执行的步骤列表
  List<TestStep> get executedSteps => List.unmodifiable(_executedSteps);

  /// 获取执行结果摘要
  String getSummary() {
    if (_executedSteps.isEmpty) return 'No steps executed';
    
    final total = _executedSteps.length;
    final passed = _executedSteps.where((s) => s.status == 'success').length;
    final failed = _executedSteps.where((s) => s.status == 'failed').length;
    
    return 'Total: $total, Passed: $passed, Failed: $failed';
  }
  
  /// 获取成功率
  double getSuccessRate() {
    if (_executedSteps.isEmpty) return 0.0;
    final passed = _executedSteps.where((s) => s.status == 'success').length;
    return passed / _executedSteps.length;
  }
}
