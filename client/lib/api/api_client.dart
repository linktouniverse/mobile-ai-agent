import 'package:dio/dio.dart';

import '../main.dart';

/// API 客户端
class ApiClient {
  late final Dio _dio;
  String? _baseUrl;

  ApiClient({String? baseUrl}) {
    _baseUrl = baseUrl ?? 'http://localhost:8000';
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl!,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    // 添加拦截器
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        logger.d('Request: ${options.method} ${options.path}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        logger.d('Response: ${response.statusCode} ${response.data}');
        return handler.next(response);
      },
      onError: (error, handler) {
        logger.e('Error: ${error.message}');
        return handler.next(error);
      },
    ));
  }

  /// 更新基础 URL
  void updateBaseUrl(String baseUrl) {
    _baseUrl = baseUrl;
    _dio.options.baseUrl = baseUrl;
  }

  /// GET 请求
  Future<T?> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<T>(
        path,
        queryParameters: queryParameters,
      );
      return response.data;
    } catch (e) {
      logger.e('GET $path error: $e');
      return null;
    }
  }

  /// POST 请求
  Future<T?> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return response.data;
    } catch (e) {
      logger.e('POST $path error: $e');
      return null;
    }
  }

  /// PUT 请求
  Future<T?> put<T>(
    String path, {
    dynamic data,
  }) async {
    try {
      final response = await _dio.put<T>(path, data: data);
      return response.data;
    } catch (e) {
      logger.e('PUT $path error: $e');
      return null;
    }
  }

  /// DELETE 请求
  Future<T?> delete<T>(String path) async {
    try {
      final response = await _dio.delete<T>(path);
      return response.data;
    } catch (e) {
      logger.e('DELETE $path error: $e');
      return null;
    }
  }
}
