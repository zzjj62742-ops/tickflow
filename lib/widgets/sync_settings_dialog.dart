import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/desktop_service.dart';
import '../services/settings_service.dart';
import '../services/webdav_client.dart';
import '../state/app_controller.dart';

class SyncSettingsDialog extends StatefulWidget {
  final AppController controller;

  const SyncSettingsDialog({super.key, required this.controller});

  @override
  State<SyncSettingsDialog> createState() => _SyncSettingsDialogState();
}

class _SyncSettingsDialogState extends State<SyncSettingsDialog> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _folderCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;
  late bool _autoSync;
  late bool _autoStart;
  late bool _minimizeToTray;
  bool _obscurePassword = true;
  bool _testing = false;
  String? _statusText;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    final cfg = widget.controller.webDavConfig;
    _urlCtrl = TextEditingController(text: cfg.serverUrl);
    _folderCtrl = TextEditingController(text: cfg.remoteFolder);
    _userCtrl = TextEditingController(text: cfg.username);
    _passCtrl = TextEditingController(text: cfg.password);
    _autoSync = cfg.autoSync;
    _autoStart = DesktopService.instance.autoStart;
    _minimizeToTray = DesktopService.instance.minimizeToTray;
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _folderCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  WebDavConfig _buildConfig() {
    return widget.controller.webDavConfig.copyWith(
      serverUrl: _urlCtrl.text.trim(),
      remoteFolder: _folderCtrl.text.trim(),
      username: _userCtrl.text.trim(),
      password: _passCtrl.text.trim(),
      autoSync: _autoSync,
    );
  }

  Future<void> _testConnection() async {
    final cfg = _buildConfig();
    if (!cfg.isConfigured) {
      setState(() {
        _statusText = '请先填完服务器地址、账号和应用密码';
        _statusIsError = true;
      });
      return;
    }
    setState(() {
      _testing = true;
      _statusText = '正在测试连接…';
      _statusIsError = false;
    });

    final client = WebDavClient(
      baseUrl: cfg.serverUrl,
      username: cfg.username,
      password: cfg.password,
    );
    try {
      await client.testConnection();
      setState(() {
        _statusText = '连接成功！可以直接保存并同步。';
        _statusIsError = false;
      });
    } catch (e) {
      setState(() {
        _statusText = '$e';
        _statusIsError = true;
      });
    } finally {
      client.close();
      setState(() => _testing = false);
    }
  }

  Future<void> _saveAndSync() async {
    final cfg = _buildConfig();
    await widget.controller.saveWebDavConfig(cfg);
    if (!cfg.isConfigured) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    setState(() {
      _testing = true;
      _statusText = '正在同步任务与附件…';
      _statusIsError = false;
    });
    final res = await widget.controller.syncNow();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _statusText = res.message;
      _statusIsError = !res.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lastSync = widget.controller.webDavConfig.lastSyncAt;
    final lastSyncStr = lastSync != null
        ? DateFormat('yyyy-MM-dd HH:mm:ss').format(lastSync.toLocal())
        : '尚未同步';

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.cloud_sync_outlined),
          SizedBox(width: 8),
          Text('坚果云 / WebDAV 双端同步'),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '坚果云配置说明：登录坚果云网页版 → 右上角账号 → 账户信息 → 安全选项 → 第三方应用管理 → 添加应用密码（不要填登录密码）。',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'WebDAV 服务器地址',
                  hintText: 'https://dav.jianguoyun.com/dav/',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _folderCtrl,
                decoration: const InputDecoration(
                  labelText: '同步文件夹名',
                  hintText: 'TickFlow',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _userCtrl,
                decoration: const InputDecoration(
                  labelText: '坚果云账号（邮箱）',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'WebDAV 应用密码',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('修改任务后自动后台同步'),
                subtitle: Text('上次同步：$lastSyncStr'),
                value: _autoSync,
                onChanged: (v) => setState(() => _autoSync = v),
              ),
              if (Platform.isWindows) ...[
                const Divider(),
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 2),
                  child: Text(
                    'Windows 桌面设置',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('开机自动启动'),
                  subtitle: const Text('登录 Windows 时自动启动轻滴清单'),
                  value: _autoStart,
                  onChanged: (v) async {
                    setState(() => _autoStart = v);
                    await DesktopService.instance.setAutoStart(v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('关闭窗口时最小化到系统托盘'),
                  subtitle: const Text('点右上角 × 不退出，右键托盘图标可彻底退出'),
                  value: _minimizeToTray,
                  onChanged: (v) async {
                    setState(() => _minimizeToTray = v);
                    await DesktopService.instance.setMinimizeToTray(v);
                  },
                ),
              ],
              if (_statusText != null) ...[
                const SizedBox(height: 6),
                Text(
                  _statusText!,
                  style: TextStyle(
                    fontSize: 12,
                    color: _statusIsError ? Colors.redAccent : Colors.green,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _testing ? null : () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
        OutlinedButton(
          onPressed: _testing ? null : _testConnection,
          child: const Text('测试连接'),
        ),
        FilledButton.icon(
          onPressed: _testing ? null : _saveAndSync,
          icon: _testing
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.sync, size: 18),
          label: const Text('保存并立即同步'),
        ),
      ],
    );
  }
}
