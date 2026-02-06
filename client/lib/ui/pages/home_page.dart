import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../providers/providers.dart';
import '../../services/websocket_service.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceId = ref.watch(deviceIdProvider);
    final connectionState = ref.watch(connectionStateProvider);
    final currentTask = ref.watch(currentTaskProvider);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Test Agent'),
        centerTitle: true,
        actions: [
          _buildConnectionIndicator(connectionState),
          SizedBox(width: 16.w),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 设备信息卡片
            _buildDeviceCard(context, deviceId, connectionState),
            SizedBox(height: 24.h),
            
            // 状态概览
            const Text(
              '状态概览',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatusCard(
                    icon: Icons.circle,
                    title: '连接状态',
                    value: _getConnectionText(connectionState),
                    color: _getConnectionColor(connectionState),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildStatusCard(
                    icon: Icons.task_alt,
                    title: '当前任务',
                    value: currentTask?.testCaseName ?? '无',
                    color: currentTask != null ? Colors.orange : Colors.grey,
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 24.h),
            
            // 最近任务
            const Text(
              '最近任务',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            
            Expanded(
              child: _buildRecentTasksList(ref),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildConnectionIndicator(AsyncValue<ConnectionState> state) {
    final color = state.when(
      data: (s) => switch (s) {
        ConnectionState.connected => Colors.green,
        ConnectionState.connecting => Colors.orange,
        ConnectionState.error => Colors.red,
        _ => Colors.grey,
      },
      loading: () => Colors.grey,
      error: (_, __) => Colors.red,
    );
    
    return Container(
      width: 12.w,
      height: 12.w,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
  
  Widget _buildDeviceCard(
    BuildContext context,
    String deviceId,
    AsyncValue<ConnectionState> connectionState,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.phone_android,
                  size: 32.w,
                  color: Theme.of(context).colorScheme.primary,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '设备 ID',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        deviceId,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildConnectionStatusChip(connectionState),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildConnectionStatusChip(AsyncValue<ConnectionState> state) {
    return state.when(
      data: (s) {
        final (text, color) = switch (s) {
          ConnectionState.connected => ('已连接', Colors.green),
          ConnectionState.connecting => ('连接中', Colors.orange),
          ConnectionState.error => ('错误', Colors.red),
          _ => ('离线', Colors.grey),
        };
        
        return Chip(
          label: Text(text),
          backgroundColor: color.withOpacity(0.1),
          labelStyle: TextStyle(color: color, fontSize: 12),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        );
      },
      loading: () => const Chip(label: Text('...')),
      error: (_, __) => const Chip(
        label: Text('错误'),
        backgroundColor: Colors.red,
      ),
    );
  }
  
  Widget _buildStatusCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32.w),
            SizedBox(height: 8.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRecentTasksList(WidgetRef ref) {
    final deviceId = ref.watch(deviceIdProvider);
    final tasksAsync = ref.watch(deviceTasksProvider(deviceId));

    return tasksAsync.when(
      data: (tasksData) {
        final tasks = tasksData?['tasks'] as List<dynamic>? ?? [];
        if (tasks.isEmpty) {
          return _buildEmptyTasksView();
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: tasks.length > 5 ? 5 : tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index] as Map<String, dynamic>;
            return _buildTaskItem(task);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('加载失败: $e', style: TextStyle(color: Colors.grey[600])),
      ),
    );
  }

  Widget _buildEmptyTasksView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 64.w,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16.h),
          Text(
            '暂无任务记录',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(Map<String, dynamic> task) {
    final status = task['status'] as String? ?? 'unknown';
    final statusColor = _getTaskStatusColor(status);
    final statusText = _getTaskStatusText(status);

    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.1),
          child: Icon(Icons.task_alt, color: statusColor, size: 20.w),
        ),
        title: Text(
          '任务 ${task['task_id'] ?? 'N/A'}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '状态: $statusText',
          style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
        ),
        trailing: Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4.r),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontSize: 10.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Color _getTaskStatusColor(String status) {
    return switch (status) {
      'pending' => Colors.orange,
      'running' => Colors.blue,
      'completed' => Colors.green,
      'failed' => Colors.red,
      'cancelled' => Colors.grey,
      _ => Colors.grey,
    };
  }

  String _getTaskStatusText(String status) {
    return switch (status) {
      'pending' => '待执行',
      'running' => '执行中',
      'completed' => '已完成',
      'failed' => '失败',
      'cancelled' => '已取消',
      _ => '未知',
    };
  }
  
  String _getConnectionText(AsyncValue<ConnectionState> state) {
    return state.when(
      data: (s) => switch (s) {
        ConnectionState.connected => '已连接',
        ConnectionState.connecting => '连接中',
        ConnectionState.error => '连接错误',
        _ => '离线',
      },
      loading: () => '加载中',
      error: (_, __) => '错误',
    );
  }
  
  Color _getConnectionColor(AsyncValue<ConnectionState> state) {
    return state.when(
      data: (s) => switch (s) {
        ConnectionState.connected => Colors.green,
        ConnectionState.connecting => Colors.orange,
        ConnectionState.error => Colors.red,
        _ => Colors.grey,
      },
      loading: () => Colors.grey,
      error: (_, __) => Colors.red,
    );
  }
}
