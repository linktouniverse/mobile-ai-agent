import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';

import '../main.dart';
import '../models/models.dart';

/// WebSocket 连接状态
enum ConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// WebSocket 服务
class WebSocketService {
  WebSocketChannel? _channel;
  ConnectionState _state = ConnectionState.disconnected;
  
  // 状态流
  final _stateController = StreamController<ConnectionState>.broadcast();
  Stream<ConnectionState> get stateStream => _stateController.stream;
  ConnectionState get state => _state;
  
  // 消息流
  final _messageController = StreamController<WSMessage>.broadcast();
  Stream<WSMessage> get messageStream => _messageController.stream;
  
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  
  String? _deviceId;
  String? _serverUrl;
  
  // 最后一次收到心跳确认的时间
  DateTime? _lastHeartbeatAck;
  
  /// 连接到服务器
  Future<void> connect(String deviceId, String serverUrl) async {
    _deviceId = deviceId;
    _serverUrl = serverUrl;
    
    await _connect();
  }
  
  Future<void> _connect() async {
    if (_deviceId == null || _serverUrl == null) return;
    
    try {
      _setState(ConnectionState.connecting);
      
      // 将 http/https 转换为 ws/wss
      var wsUrlBase = _serverUrl!;
      if (wsUrlBase.startsWith('https://')) {
        wsUrlBase = wsUrlBase.replaceFirst('https://', 'wss://');
      } else if (wsUrlBase.startsWith('http://')) {
        wsUrlBase = wsUrlBase.replaceFirst('http://', 'ws://');
      }
      
      final wsUrl = '$wsUrlBase/ws/device/$_deviceId';
      logger.i('Connecting to WebSocket: $wsUrl');
      
      _channel = IOWebSocketChannel.connect(
        wsUrl,
        pingInterval: const Duration(seconds: 30),
      );
      
      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );
      
      _setState(ConnectionState.connected);
      _lastHeartbeatAck = DateTime.now();
      
      // 发送注册消息
      _sendRegisterMessage();
      
      // 启动心跳
      _startHeartbeat();
      
    } catch (e) {
      logger.e('WebSocket connection error: $e');
      _setState(ConnectionState.error);
      _scheduleReconnect();
    }
  }
  
  void _setState(ConnectionState state) {
    _state = state;
    _stateController.add(state);
  }
  
  void _onMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String);
      final wsMessage = WSMessage.fromJson(data);
      
      logger.d('Received: ${wsMessage.type}');
      
      // 处理心跳确认
      if (wsMessage.type == WSMessageType.heartbeatAck) {
        _lastHeartbeatAck = DateTime.now();
      }
      
      _messageController.add(wsMessage);
    } catch (e) {
      logger.e('Error parsing message: $e');
    }
  }
  
  void _onError(error) {
    logger.e('WebSocket error: $error');
    _setState(ConnectionState.error);
    _scheduleReconnect();
  }
  
  void _onDone() {
    logger.w('WebSocket closed');
    _setState(ConnectionState.disconnected);
    _scheduleReconnect();
  }
  
  void _scheduleReconnect() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (_state != ConnectionState.connected) {
        logger.i('Attempting to reconnect...');
        _connect();
      }
    });
  }
  
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _sendHeartbeat(),
    );
  }
  
  void _sendHeartbeat() {
    // 检查是否超时 (5分钟)
    if (_lastHeartbeatAck != null) {
      final diff = DateTime.now().difference(_lastHeartbeatAck!);
      if (diff.inMinutes >= 5) {
        logger.w('Heartbeat timeout, reconnecting...');
        disconnect();
        _scheduleReconnect();
        return;
      }
    }
    
    final message = WSMessage(
      type: WSMessageType.heartbeat,
      data: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    
    sendMessage(message);
  }
  
  void _sendRegisterMessage() {
    final message = WSMessage(
      type: 'register',
      data: {
        'platform': Platform.isAndroid ? 'android' : 'ios',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    
    sendMessage(message);
  }
  
  /// 发送消息
  void sendMessage(WSMessage message) {
    if (_channel != null && _state == ConnectionState.connected) {
      final json = jsonEncode(message.toJson());
      _channel!.sink.add(json);
    }
  }
  
  /// 断开连接
  void disconnect() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
    _setState(ConnectionState.disconnected);
  }
  
  /// 接受任务
  void acceptTask(String taskId) {
    sendMessage(WSMessage(
      type: WSMessageType.taskAccept,
      data: {'task_id': taskId},
    ));
  }
  
  /// 拒绝任务
  void rejectTask(String taskId, String reason) {
    sendMessage(WSMessage(
      type: WSMessageType.taskReject,
      data: {
        'task_id': taskId,
        'reason': reason,
      },
    ));
  }
  
  /// 上报任务步骤
  void reportTaskStep(String taskId, TestStep step) {
    sendMessage(WSMessage(
      type: WSMessageType.taskStep,
      data: {
        'task_id': taskId,
        'step_number': step.stepNumber,
        'action': step.action,
        'target': step.target,
        'status': step.status,
        'result': step.result,
        'ai_thinking': step.aiThinking,
      },
    ));
  }
  
  /// 上报任务完成
  void reportTaskComplete(
    String taskId,
    TaskStatus status,
    String summary,
    int totalSteps,
    int passedSteps,
    int failedSteps,
  ) {
    sendMessage(WSMessage(
      type: status == TaskStatus.completed
          ? WSMessageType.taskComplete
          : WSMessageType.taskFailed,
      data: {
        'task_id': taskId,
        'status': status.name,
        'summary': summary,
        'total_steps': totalSteps,
        'passed_steps': passedSteps,
        'failed_steps': failedSteps,
      },
    ));
  }
  
  void dispose() {
    disconnect();
    _stateController.close();
    _messageController.close();
  }
}
