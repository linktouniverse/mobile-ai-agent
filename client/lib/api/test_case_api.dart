import '../models/models.dart';
import 'api_client.dart';

/// 测试用例 API 服务
class TestCaseApi {
  final ApiClient _client;

  TestCaseApi(this._client);

  /// 获取测试用例列表
  Future<(Map<String, dynamic>?, int)> getTestCases({
    String? category,
    String? tag,
    int skip = 0,
    int limit = 100,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      '/test-cases',
      queryParameters: {
        if (category != null) 'category': category,
        if (tag != null) 'tag': tag,
        'skip': skip,
        'limit': limit,
      },
    );

    if (data == null) return (null, 0);

    return (data, data['total'] as int? ?? 0);
  }

  /// 获取测试用例详情 (返回原始数据，使用时需要转换)
  Future<Map<String, dynamic>?> getTestCase(int testCaseId) async {
    return await _client.get<Map<String, dynamic>>('/test-cases/$testCaseId');
  }

  /// 创建测试用例
  Future<Map<String, dynamic>?> createTestCase({
    required String name,
    required String testSteps,
    String? description,
    String? expectedResult,
    String? targetPackage,
    String? targetAppName,
    List<String>? tags,
    String? category,
  }) async {
    return await _client.post<Map<String, dynamic>>(
      '/test-cases',
      data: {
        'name': name,
        'test_steps': testSteps,
        if (description != null) 'description': description,
        if (expectedResult != null) 'expected_result': expectedResult,
        if (targetPackage != null) 'target_package': targetPackage,
        if (targetAppName != null) 'target_app_name': targetAppName,
        if (tags != null) 'tags': tags,
        if (category != null) 'category': category,
      },
    );
  }

  /// 更新测试用例
  Future<Map<String, dynamic>?> updateTestCase(
    int testCaseId, {
    String? name,
    String? testSteps,
    String? description,
    String? expectedResult,
    String? targetPackage,
    String? targetAppName,
    List<String>? tags,
    String? category,
  }) async {
    return await _client.put<Map<String, dynamic>>(
      '/test-cases/$testCaseId',
      data: {
        if (name != null) 'name': name,
        if (testSteps != null) 'test_steps': testSteps,
        if (description != null) 'description': description,
        if (expectedResult != null) 'expected_result': expectedResult,
        if (targetPackage != null) 'target_package': targetPackage,
        if (targetAppName != null) 'target_app_name': targetAppName,
        if (tags != null) 'tags': tags,
        if (category != null) 'category': category,
      },
    );
  }

  /// 删除测试用例
  Future<bool> deleteTestCase(int testCaseId) async {
    final result = await _client.delete<Map<String, dynamic>>(
      '/test-cases/$testCaseId',
    );
    return result != null;
  }
}
