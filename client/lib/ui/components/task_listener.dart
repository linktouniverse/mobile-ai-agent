import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';

/// 全局 Navigator Key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// 任务监听器
/// 监听 WebSocket 消息并处理任务相关逻辑
class TaskListener extends ConsumerStatefulWidget {
  final Widget child;

  const TaskListener({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<TaskListener> createState() => _TaskListenerState();
}

class _TaskListenerState extends ConsumerState<TaskListener> {
  ProviderSubscription<AsyncValue<WSMessage>>? _subscription;

  @override
  void initState() {
    super.initState();
    _setupMessageListener();
  }

  void _setupMessageListener() {
    // 监听 WebSocket 消息
    _subscription = ref.listenManual(wsMessageProvider, (previous, next) {
      next.whenData((message) {
        _handleMessage(message);
      });
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  void _handleMessage(WSMessage message) {
    switch (message.type) {
      case WSMessageType.aiConfig:
        _handleAIConfig(message.data);
        break;

      case WSMessageType.taskAssign:
        _handleTaskAssign(message.data);
        break;

      case WSMessageType.error:
        _handleError(message.data);
        break;
    }
  }

  void _handleAIConfig(Map<String, dynamic> data) {
    final config = AIConfig(
      provider: data['provider'] ?? 'openai',
      modelName: data['model_name'] ?? 'gpt-4',
      apiKey: data['api_key'],
      baseUrl: data['base_url'],
      temperature: (data['temperature'] ?? 0.3).toDouble(),
      maxTokens: data['max_tokens'] ?? 2000,
      systemPrompt: data['system_prompt'],
    );

    // 更新 AI 配置
    ref.read(aiConfigProvider.notifier).state = config;

    // 更新 AI 服务
    ref.read(aiServiceProvider).updateConfig(config);

    // 显示通知
    _showNotification('配置更新', 'AI 配置已从服务端同步');
  }

  void _handleTaskAssign(Map<String, dynamic> data) {
    final task = TestTask(
      taskId: data['task_id'],
      testCaseId: data['test_case_id'],
      testCaseName: data['test_case_name'],
      testSteps: data['test_steps'],
      targetPackage: data['target_package'],
      targetAppName: data['target_app_name'],
      aiConfig: AIConfig(
        provider: data['ai_config']['provider'] ?? 'openai',
        modelName: data['ai_config']['model_name'] ?? 'gpt-4',
        apiKey: data['ai_config']['api_key'],
        baseUrl: data['ai_config']['base_url'],
        temperature: (data['ai_config']['temperature'] ?? 0.3).toDouble(),
        maxTokens: data['ai_config']['max_tokens'] ?? 2000,
        systemPrompt: data['ai_config']['system_prompt'],
      ),
      status: TaskStatus.pending,
      createdAt: DateTime.now(),
    );

    // 设置当前任务
    ref.read(currentTaskProvider.notifier).state = task;

    // 清空之前的步骤
    ref.read(taskStepsProvider.notifier).state = [];

    // 更新 AI 配置
    ref.read(aiServiceProvider).updateConfig(task.aiConfig);

    // 显示任务接收通知
    _showTaskReceivedDialog(task);
  }

  void _handleError(Map<String, dynamic> data) {
    _showNotification('错误', data['message'] ?? '未知错误');
  }

  void _showTaskReceivedDialog(TestTask task) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('收到测试任务'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('任务: ${task.testCaseName}'),
            const SizedBox(height: 8),
            Text('ID: ${task.taskId}'),
            if (task.targetAppName != null) ...[
              const SizedBox(height: 8),
              Text('目标应用: ${task.targetAppName}'),
            ],
            const SizedBox(height: 16),
            const Text(
              '是否立即开始执行？',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _rejectTask(task.taskId);
            },
            child: const Text('拒绝'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _acceptTask(task.taskId);
            },
            child: const Text('接受'),
          ),
        ],
      ),
    );
  }

  void _acceptTask(String taskId) {
    final wsService = ref.read(webSocketServiceProvider);
    wsService.acceptTask(taskId);

    // 切换到任务页面
    // TODO: 实现页面切换

    _showNotification('任务已接受', '正在准备执行...');
  }

  void _rejectTask(String taskId) {
    final wsService = ref.read(webSocketServiceProvider);
    wsService.rejectTask(taskId, '用户拒绝');

    // 清理任务
    ref.read(currentTaskProvider.notifier).state = null;
  }

  void _showNotification(String title, String body) {
    final context = navigatorKey.currentContext;
    if (context == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $body'),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
