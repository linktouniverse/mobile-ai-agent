import 'package:freezed_annotation/freezed_annotation.dart';

part 'models.freezed.dart';
part 'models.g.dart';

/// 设备状态
enum DeviceStatus {
  online,
  offline,
  busy,
  error,
}

/// 任务状态
enum TaskStatus {
  pending,
  running,
  completed,
  failed,
  cancelled,
}

/// WebSocket 消息类型
class WSMessageType {
  static const String heartbeat = 'heartbeat';
  static const String heartbeatAck = 'heartbeat_ack';
  static const String deviceStatus = 'device_status';
  static const String taskAssign = 'task_assign';
  static const String taskAccept = 'task_accept';
  static const String taskReject = 'task_reject';
  static const String taskStart = 'task_start';
  static const String taskStep = 'task_step';
  static const String taskComplete = 'task_complete';
  static const String taskFailed = 'task_failed';
  static const String aiConfig = 'ai_config';
  static const String error = 'error';
}

/// 设备信息
@freezed
class DeviceInfo with _$DeviceInfo {
  const factory DeviceInfo({
    required String deviceId,
    String? deviceName,
    String? platform,
    String? osVersion,
    String? appVersion,
    @Default(DeviceStatus.offline) DeviceStatus status,
    DateTime? lastHeartbeat,
  }) = _DeviceInfo;

  factory DeviceInfo.fromJson(Map<String, dynamic> json) =>
      _$DeviceInfoFromJson(json);
}

/// AI 配置
@freezed
class AIConfig with _$AIConfig {
  const factory AIConfig({
    required String provider,
    required String modelName,
    String? apiKey,
    String? baseUrl,
    @Default(0.3) double temperature,
    @Default(2000) int maxTokens,
    String? systemPrompt,
  }) = _AIConfig;

  factory AIConfig.fromJson(Map<String, dynamic> json) =>
      _$AIConfigFromJson(json);
}

/// 测试任务
@freezed
class TestTask with _$TestTask {
  const factory TestTask({
    required String taskId,
    required int testCaseId,
    required String testCaseName,
    required String testSteps,
    String? targetPackage,
    String? targetAppName,
    required AIConfig aiConfig,
    @Default(TaskStatus.pending) TaskStatus status,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
  }) = _TestTask;

  factory TestTask.fromJson(Map<String, dynamic> json) =>
      _$TestTaskFromJson(json);
}

/// 测试步骤
@freezed
class TestStep with _$TestStep {
  const factory TestStep({
    required int stepNumber,
    required String action,
    required String target,
    Map<String, dynamic>? params,
    String? expectation,
    @Default('pending') String status,
    String? result,
    String? screenshotPath,
    String? aiThinking,
  }) = _TestStep;

  factory TestStep.fromJson(Map<String, dynamic> json) =>
      _$TestStepFromJson(json);
}

/// WebSocket 消息
@freezed
class WSMessage with _$WSMessage {
  const factory WSMessage({
    required String type,
    @Default({}) Map<String, dynamic> data,
    DateTime? timestamp,
  }) = _WSMessage;

  factory WSMessage.fromJson(Map<String, dynamic> json) =>
      _$WSMessageFromJson(json);
}

/// 服务器配置
@freezed
class ServerConfig with _$ServerConfig {
  const factory ServerConfig({
    @Default('ws://localhost:8000') String wsUrl,
    @Default('http://localhost:8000') String apiUrl,
    @Default(10) int heartbeatInterval,
  }) = _ServerConfig;

  factory ServerConfig.fromJson(Map<String, dynamic> json) =>
      _$ServerConfigFromJson(json);
}

/// 测试用例
@freezed
class TestCase with _$TestCase {
  const factory TestCase({
    required int id,
    required String name,
    String? description,
    required String testSteps,
    String? expectedResult,
    String? targetPackage,
    String? targetAppName,
    List<String>? tags,
    String? category,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _TestCase;

  factory TestCase.fromJson(Map<String, dynamic> json) =>
      _$TestCaseFromJson(json);
}
