import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../models/models.dart';
import '../../providers/providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceId = ref.watch(deviceIdProvider);
    final serverConfig = ref.watch(serverConfigProvider);
    final aiConfig = ref.watch(aiConfigProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          // 设备信息
          _buildSectionHeader('设备信息'),
          _buildInfoTile(
            icon: Icons.devices,
            title: '设备 ID',
            subtitle: deviceId,
            onCopy: () => _copyToClipboard(context, deviceId),
          ),

          const Divider(),

          // 服务器配置
          _buildSectionHeader('服务器配置'),
          ListTile(
            leading: const Icon(Icons.computer),
            title: const Text('服务器地址'),
            subtitle: Text(serverConfig.wsUrl),
            trailing: const Icon(Icons.edit),
            onTap: () => _showServerConfigDialog(context, ref, serverConfig),
          ),

          const Divider(),

          // AI 配置
          _buildSectionHeader('AI 配置'),
          if (aiConfig != null) ...[
            _buildInfoTile(
              icon: Icons.psychology,
              title: 'AI 模型',
              subtitle: '${aiConfig.provider} - ${aiConfig.modelName}',
            ),
            _buildInfoTile(
              icon: Icons.key,
              title: 'API Key',
              subtitle: aiConfig.apiKey != null
                  ? '${aiConfig.apiKey!.substring(0, 8)}...'
                  : '未设置',
            ),
          ] else ...[
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('等待服务端下发配置'),
              subtitle: Text('AI 配置将由服务端自动下发'),
            ),
          ],

          const Divider(),

          // 连接控制
          _buildSectionHeader('连接控制'),
          Consumer(
            builder: (context, ref, child) {
              final connectionState = ref.watch(connectionStateProvider);
              final isConnected = connectionState.when(
                data: (s) => s == ConnectionState.connected,
                loading: () => false,
                error: (_, __) => false,
              );

              return ListTile(
                leading: Icon(
                  isConnected ? Icons.link : Icons.link_off,
                  color: isConnected ? Colors.green : Colors.grey,
                ),
                title: Text(isConnected ? '断开连接' : '重新连接'),
                subtitle: Text(
                  isConnected ? '当前已连接到服务端' : '当前未连接',
                ),
                onTap: () => _toggleConnection(ref, isConnected),
              );
            },
          ),

          const Divider(),

          // 关于
          _buildSectionHeader('关于'),
          const AboutListTile(
            icon: Icon(Icons.info),
            applicationName: 'AI Test Agent',
            applicationVersion: '1.0.0',
            applicationLegalese: '© 2026 AI Test Platform',
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onCopy,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onCopy != null
          ? IconButton(
              icon: const Icon(Icons.copy),
              onPressed: onCopy,
            )
          : null,
    );
  }

  void _copyToClipboard(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已复制到剪贴板')),
      );
    }
  }

  void _showServerConfigDialog(
    BuildContext context,
    WidgetRef ref,
    ServerConfig currentConfig,
  ) {
    final wsUrlController = TextEditingController(text: currentConfig.wsUrl);
    final apiUrlController = TextEditingController(text: currentConfig.apiUrl);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('服务器配置'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: wsUrlController,
              decoration: const InputDecoration(
                labelText: 'WebSocket 地址',
                hintText: 'ws://localhost:8000',
              ),
            ),
            SizedBox(height: 16.h),
            TextField(
              controller: apiUrlController,
              decoration: const InputDecoration(
                labelText: 'API 地址',
                hintText: 'http://localhost:8000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final newConfig = ServerConfig(
                wsUrl: wsUrlController.text,
                apiUrl: apiUrlController.text,
                heartbeatInterval: currentConfig.heartbeatInterval,
              );
              ref.read(serverConfigProvider.notifier).updateConfig(newConfig);
              Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _toggleConnection(WidgetRef ref, bool isConnected) {
    final wsService = ref.read(webSocketServiceProvider);

    if (isConnected) {
      wsService.disconnect();
    } else {
      final deviceId = ref.read(deviceIdProvider);
      final serverConfig = ref.read(serverConfigProvider);

      // 将 ws:// 或 wss:// 替换为 http:// 或 https://
      var httpUrl = serverConfig.wsUrl;
      if (httpUrl.startsWith('wss://')) {
        httpUrl = httpUrl.replaceFirst('wss://', 'https://');
      } else if (httpUrl.startsWith('ws://')) {
        httpUrl = httpUrl.replaceFirst('ws://', 'http://');
      }

      wsService.connect(deviceId, httpUrl);
    }
  }
}
