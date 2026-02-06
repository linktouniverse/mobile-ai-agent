import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';

class TasksPage extends ConsumerWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTask = ref.watch(currentTaskProvider);
    final taskSteps = ref.watch(taskStepsProvider);
    final isRunning = ref.watch(isTaskRunningProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('任务执行'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 当前任务信息
          if (currentTask != null) ...[
            _buildTaskHeader(currentTask),
            SizedBox(height: 16.h),
          ],

          // 执行控制按钮
          if (currentTask != null)
            _buildControlButtons(context, ref, isRunning),

          SizedBox(height: 16.h),

          // 执行步骤列表
          Expanded(
            child: taskSteps.isEmpty
                ? _buildEmptyState()
                : _buildStepsList(taskSteps),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskHeader(TestTask task) {
    return Container(
      margin: EdgeInsets.all(16.w),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.indigo.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.indigo.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: _getStatusColor(task.status),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(
                  _getStatusText(task.status),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  task.testCaseName,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            '任务 ID: ${task.taskId}',
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey[600],
            ),
          ),
          if (task.targetAppName != null) ...[
            SizedBox(height: 4.h),
            Text(
              '目标应用: ${task.targetAppName}',
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey[600],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButtons(
    BuildContext context,
    WidgetRef ref,
    bool isRunning,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isRunning
                  ? null
                  : () => _startTask(ref),
              icon: const Icon(Icons.play_arrow),
              label: const Text('开始执行'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12.h),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: isRunning
                  ? () => _stopTask(ref)
                  : null,
              icon: const Icon(Icons.stop),
              label: const Text('停止执行'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12.h),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 64.w,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16.h),
          Text(
            '暂无执行任务',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16.sp,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            '等待服务端下发任务...',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsList(List<TestStep> steps) {
    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        return _buildStepItem(step, index + 1);
      },
    );
  }

  Widget _buildStepItem(TestStep step, int number) {
    final statusColor = _getStepStatusColor(step.status);
    final statusIcon = _getStepStatusIcon(step.status);

    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.1),
          child: Icon(statusIcon, color: statusColor, size: 20.w),
        ),
        title: Text(
          '步骤 $number: ${step.action}',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          step.target,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.sp),
        ),
        trailing: Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4.r),
          ),
          child: Text(
            step.status.toUpperCase(),
            style: TextStyle(
              color: statusColor,
              fontSize: 10.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('操作', step.action),
                _buildDetailRow('目标', step.target),
                if (step.params != null)
                  _buildDetailRow('参数', step.params.toString()),
                if (step.expectation != null)
                  _buildDetailRow('期望', step.expectation!),
                if (step.result != null)
                  _buildDetailRow('结果', step.result!),
                if (step.aiThinking != null) ...[
                  SizedBox(height: 8.h),
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI 思考过程',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          step.aiThinking!,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.grey[600],
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _startTask(WidgetRef ref) {
    final task = ref.read(currentTaskProvider);
    if (task == null) return;

    final automationService = ref.read(automationServiceProvider);
    final wsService = ref.read(webSocketServiceProvider);

    // 接受任务
    wsService.acceptTask(task.taskId);

    // 执行任务
    automationService.executeTask(task).then((_) {
      // 任务完成，上报结果
      final summary = automationService.getSummary();
      final successRate = automationService.getSuccessRate();
      final executedSteps = automationService.executedSteps;

      wsService.reportTaskComplete(
        task.taskId,
        successRate >= 0.8 ? TaskStatus.completed : TaskStatus.failed,
        summary,
        executedSteps.length,
        executedSteps.where((s) => s.status == 'success').length,
        executedSteps.where((s) => s.status == 'failed').length,
      );

      // 清理任务
      ref.read(currentTaskProvider.notifier).state = null;
      ref.read(taskStepsProvider.notifier).state = [];
    });
  }

  void _stopTask(WidgetRef ref) {
    final automationService = ref.read(automationServiceProvider);
    automationService.stopTask();
  }

  Color _getStatusColor(TaskStatus status) {
    return switch (status) {
      TaskStatus.pending => Colors.orange,
      TaskStatus.running => Colors.blue,
      TaskStatus.completed => Colors.green,
      TaskStatus.failed => Colors.red,
      TaskStatus.cancelled => Colors.grey,
    };
  }

  String _getStatusText(TaskStatus status) {
    return switch (status) {
      TaskStatus.pending => '待执行',
      TaskStatus.running => '执行中',
      TaskStatus.completed => '已完成',
      TaskStatus.failed => '失败',
      TaskStatus.cancelled => '已取消',
    };
  }

  Color _getStepStatusColor(String status) {
    return switch (status) {
      'success' => Colors.green,
      'failed' => Colors.red,
      'skipped' => Colors.orange,
      _ => Colors.grey,
    };
  }

  IconData _getStepStatusIcon(String status) {
    return switch (status) {
      'success' => Icons.check_circle,
      'failed' => Icons.error,
      'skipped' => Icons.skip_next,
      _ => Icons.timelapse,
    };
  }
}
