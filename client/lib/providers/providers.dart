import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../api/api_client.dart';
import '../api/device_api.dart';
import '../api/task_api.dart';
import '../api/test_case_api.dart';
import '../models/models.dart';
import '../services/ai_service.dart';
import '../services/automation_service.dart';
import '../services/websocket_service.dart';

/// SharedPreferences Provider
final sharedPrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Override in main');
});

/// 服务器配置 Provider
final serverConfigProvider = StateNotifierProvider<ServerConfigNotifier, ServerConfig>((ref) {
  return ServerConfigNotifier(ref.watch(sharedPrefsProvider));
});

class ServerConfigNotifier extends StateNotifier<ServerConfig> {
  final SharedPreferences _prefs;
  
  ServerConfigNotifier(this._prefs) : super(const ServerConfig()) {
    _loadConfig();
  }
  
  void _loadConfig() {
    final wsUrl = _prefs.getString('server_ws_url') ?? 'ws://localhost:8000';
    final apiUrl = _prefs.getString('server_api_url') ?? 'http://localhost:8000';
    final interval = _prefs.getInt('heartbeat_interval') ?? 10;
    
    state = ServerConfig(
      wsUrl: wsUrl,
      apiUrl: apiUrl,
      heartbeatInterval: interval,
    );
  }
  
  Future<void> updateConfig(ServerConfig config) async {
    await _prefs.setString('server_ws_url', config.wsUrl);
    await _prefs.setString('server_api_url', config.apiUrl);
    await _prefs.setInt('heartbeat_interval', config.heartbeatInterval);
    state = config;
  }
}

/// 设备 ID Provider
final deviceIdProvider = StateNotifierProvider<DeviceIdNotifier, String>((ref) {
  return DeviceIdNotifier(ref.watch(sharedPrefsProvider));
});

class DeviceIdNotifier extends StateNotifier<String> {
  final SharedPreferences _prefs;
  
  DeviceIdNotifier(this._prefs) : super('') {
    _loadDeviceId();
  }
  
  void _loadDeviceId() {
    var deviceId = _prefs.getString('device_id');
    if (deviceId == null) {
      deviceId = const Uuid().v4().substring(0, 8);
      _prefs.setString('device_id', deviceId);
    }
    state = deviceId;
  }
}

/// WebSocket Service Provider
final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  return WebSocketService();
});

/// 连接状态 Provider
final connectionStateProvider = StreamProvider<ConnectionState>((ref) {
  return ref.watch(webSocketServiceProvider).stateStream;
});

/// WebSocket 消息 Provider
final wsMessageProvider = StreamProvider<WSMessage>((ref) {
  return ref.watch(webSocketServiceProvider).messageStream;
});

/// AI Service Provider
final aiServiceProvider = Provider<AIService>((ref) {
  return AIService();
});

/// AI 配置 Provider
final aiConfigProvider = StateProvider<AIConfig?>((ref) => null);

/// 当前任务 Provider
final currentTaskProvider = StateProvider<TestTask?>((ref) => null);

/// 任务执行步骤 Provider
final taskStepsProvider = StateProvider<List<TestStep>>((ref) => []);

/// 自动化服务 Provider
final automationServiceProvider = Provider<AutomationService>((ref) {
  return AutomationService(
    aiService: ref.watch(aiServiceProvider),
    onStepExecuted: (step) {
      final steps = ref.read(taskStepsProvider);
      ref.read(taskStepsProvider.notifier).state = [...steps, step];
      
      // 上报步骤执行结果到服务端
      final currentTask = ref.read(currentTaskProvider);
      if (currentTask != null) {
        ref.read(webSocketServiceProvider).reportTaskStep(
          currentTask.taskId,
          step,
        );
      }
    },
    onScreenshot: (stepNumber, base64) {
      // TODO: 保存截图
    },
  );
});

/// 任务运行状态 Provider
final isTaskRunningProvider = StateProvider<bool>((ref) {
  return ref.watch(automationServiceProvider).isRunning;
});

// ==================== API Providers ====================

/// API 客户端 Provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final serverConfig = ref.watch(serverConfigProvider);
  return ApiClient(baseUrl: serverConfig.apiUrl);
});

/// 设备 API Provider
final deviceApiProvider = Provider<DeviceApi>((ref) {
  return DeviceApi(ref.watch(apiClientProvider));
});

/// 任务 API Provider
final taskApiProvider = Provider<TaskApi>((ref) {
  return TaskApi(ref.watch(apiClientProvider));
});

/// 测试用例 API Provider
final testCaseApiProvider = Provider<TestCaseApi>((ref) {
  return TestCaseApi(ref.watch(apiClientProvider));
});

/// 设备任务列表 Provider
final deviceTasksProvider = FutureProvider.family<Map<String, dynamic>?, String>((ref, deviceId) async {
  final taskApi = ref.watch(taskApiProvider);
  final (data, _) = await taskApi.getTasks(
    deviceId: deviceId,
    limit: 5,
  );
  return data;
});
