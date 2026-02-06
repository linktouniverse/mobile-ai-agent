import '../models/models.dart';
import 'api_client.dart';

/// 设备 API 服务
class DeviceApi {
  final ApiClient _client;

  DeviceApi(this._client);

  /// 获取设备列表
  Future<List<DeviceInfo>?> getDevices({
    String? status,
    String? platform,
    int skip = 0,
    int limit = 100,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      '/devices',
      queryParameters: {
        if (status != null) 'status': status,
        if (platform != null) 'platform': platform,
        'skip': skip,
        'limit': limit,
      },
    );

    if (data == null) return null;

    final devices = data['devices'] as List<dynamic>?;
    return devices
        ?.map((d) => DeviceInfo.fromJson(d as Map<String, dynamic>))
        .toList();
  }

  /// 获取设备详情
  Future<DeviceInfo?> getDevice(String deviceId) async {
    final data = await _client.get<Map<String, dynamic>>('/devices/$deviceId');
    if (data == null) return null;
    return DeviceInfo.fromJson(data);
  }

  /// 标记设备离线
  Future<bool> markOffline(String deviceId) async {
    final result = await _client.post<Map<String, dynamic>>(
      '/devices/$deviceId/offline',
    );
    return result != null;
  }

  /// 删除设备
  Future<bool> deleteDevice(String deviceId) async {
    final result = await _client.delete<Map<String, dynamic>>('/devices/$deviceId');
    return result != null;
  }
}
