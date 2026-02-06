import '../models/models.dart';
import 'api_client.dart';

/// 任务 API 服务
class TaskApi {
  final ApiClient _client;

  TaskApi(this._client);

  /// 获取任务列表
  Future<(Map<String, dynamic>?, int)> getTasks({
    String? deviceId,
    String? status,
    int skip = 0,
    int limit = 100,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      '/tasks',
      queryParameters: {
        if (deviceId != null) 'device_id': deviceId,
        if (status != null) 'status': status,
        'skip': skip,
        'limit': limit,
      },
    );

    if (data == null) return (null, 0);

    return (data, data['total'] as int? ?? 0);
  }

  /// 获取任务详情
  Future<Map<String, dynamic>?> getTask(String taskId) async {
    return await _client.get<Map<String, dynamic>>('/tasks/$taskId');
  }

  /// 创建任务
  Future<Map<String, dynamic>?> createTask({
    required String deviceId,
    required int testCaseId,
    int priority = 5,
  }) async {
    return await _client.post<Map<String, dynamic>>(
      '/tasks',
      data: {
        'device_id': deviceId,
        'test_case_id': testCaseId,
        'priority': priority,
      },
    );
  }

  /// 取消任务
  Future<bool> cancelTask(String taskId) async {
    final result = await _client.post<Map<String, dynamic>>(
      '/tasks/$taskId/cancel',
    );
    return result != null;
  }
}
