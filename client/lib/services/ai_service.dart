import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../main.dart';
import '../models/models.dart';

/// AI 服务 - 调用大模型 API
class AIService {
  AIConfig? _config;
  http.Client? _client;
  
  /// 更新配置
  void updateConfig(AIConfig config) {
    _config = config;
    
    // 创建带超时的 HTTP 客户端
    final ioc = HttpClient()
      ..connectionTimeout = const Duration(seconds: 60)
      ..idleTimeout = const Duration(seconds: 60);
    
    _client = IOClient(ioc);
    
    logger.i('AI Config updated: ${config.provider} - ${config.modelName}');
  }
  
  /// 分析测试用例，生成操作步骤
  Future<List<TestStep>?> analyzeTestCase(String testSteps) async {
    if (_config == null) {
      logger.e('AI config not set');
      return null;
    }
    
    try {
      final url = _config!.baseUrl ?? 'https://api.openai.com/v1';
      final apiKey = _config!.apiKey ?? '';
      
      final prompt = '''请分析以下测试用例并生成操作指令:

测试步骤:
$testSteps

请生成对应的操作指令 JSON 数组。只返回 JSON，不要其他解释。''';

      final response = await _client!.post(
        Uri.parse('$url/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': _config!.modelName,
          'messages': [
            if (_config!.systemPrompt != null)
              {'role': 'system', 'content': _config!.systemPrompt},
            {'role': 'user', 'content': prompt},
          ],
          'temperature': _config!.temperature,
          'max_tokens': _config!.maxTokens,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['choices'][0]['message']['content'];
        
        // 解析 JSON
        final jsonStr = _extractJson(content);
        final steps = jsonDecode(jsonStr) as List;
        
        return steps.asMap().entries.map((e) {
          final step = e.value as Map<String, dynamic>;
          return TestStep(
            stepNumber: e.key + 1,
            action: step['action'] ?? 'unknown',
            target: step['target'] ?? '',
            params: step['params'] as Map<String, dynamic>?,
            expectation: step['expectation'] as String?,
          );
        }).toList();
      } else {
        logger.e('AI API error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      logger.e('AI analyze error: $e');
      return null;
    }
  }
  
  /// 分析截图，决定下一步操作
  Future<TestStep?> analyzeScreenshot(
    String base64Image,
    String instruction,
  ) async {
    if (_config == null) return null;
    
    try {
      final url = _config!.baseUrl ?? 'https://api.openai.com/v1';
      final apiKey = _config!.apiKey ?? '';
      
      final response = await _client!.post(
        Uri.parse('$url/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4-vision-preview',
          'messages': [
            {
              'role': 'system',
              'content':
                  '你是一个移动端 UI 测试助手。请分析截图并决定下一步操作。返回 JSON 格式',
            },
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': '任务: $instruction'},
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/png;base64,$base64Image',
                  },
                },
              ],
            },
          ],
          'max_tokens': 1000,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['choices'][0]['message']['content'];
        
        final jsonStr = _extractJson(content);
        final result = jsonDecode(jsonStr) as Map<String, dynamic>;
        
        return TestStep(
          stepNumber: 0,
          action: result['action'] ?? 'wait',
          target: result['target'] ?? '',
          aiThinking: result['reason'] ?? '',
        );
      } else {
        logger.e('Vision API error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      logger.e('Vision analyze error: $e');
      return null;
    }
  }
  
  /// 从文本中提取 JSON
  String _extractJson(String text) {
    // 尝试找到 JSON 代码块
    final codeBlock = RegExp(r'```json\s*([\s\S]*?)\s*```').firstMatch(text);
    if (codeBlock != null) {
      return codeBlock.group(1)!.trim();
    }
    
    // 尝试找到 JSON 数组
    final jsonArray = RegExp(r'\[[\s\S]*\]').firstMatch(text);
    if (jsonArray != null) {
      return jsonArray.group(0)!;
    }
    
    // 尝试找到 JSON 对象
    final jsonObject = RegExp(r'\{[\s\S]*\}').firstMatch(text);
    if (jsonObject != null) {
      return jsonObject.group(0)!;
    }
    
    return text;
  }
  
  void dispose() {
    _client?.close();
  }
}
