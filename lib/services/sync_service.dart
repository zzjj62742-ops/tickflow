import 'dart:convert';
import 'dart:typed_data';

import '../models/attachment_item.dart';
import '../models/subtask_item.dart';
import '../models/task_item.dart';
import '../models/task_list.dart';
import 'attachment_service.dart';
import 'database_service.dart';
import 'settings_service.dart';
import 'webdav_client.dart';

class SyncResult {
  final bool success;
  final String message;
  final int uploadedAttachments;
  final int downloadedAttachments;
  final DateTime syncedAt;

  const SyncResult({
    required this.success,
    required this.message,
    this.uploadedAttachments = 0,
    this.downloadedAttachments = 0,
    required this.syncedAt,
  });
}

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  static List<T> mergeByUpdatedAt<T>({
    required List<T> local,
    required List<T> remote,
    required String Function(T) getId,
    required DateTime Function(T) getUpdatedAt,
  }) {
    final map = <String, T>{};
    for (final item in local) {
      map[getId(item)] = item;
    }
    for (final item in remote) {
      final id = getId(item);
      final existing = map[id];
      if (existing == null || getUpdatedAt(item).isAfter(getUpdatedAt(existing))) {
        map[id] = item;
      }
    }
    return map.values.toList();
  }

  Future<SyncResult> syncNow(WebDavConfig config) async {
    if (!config.isConfigured) {
      return SyncResult(
        success: false,
        message: '请先在同步设置中填写 WebDAV 地址、账号和应用密码',
        syncedAt: DateTime.now(),
      );
    }

    final client = WebDavClient(
      baseUrl: config.serverUrl,
      username: config.username,
      password: config.password,
    );

    try {
      final folder = config.remoteFolder.trim().isEmpty
          ? 'TickFlow'
          : config.remoteFolder.trim().replaceAll(RegExp(r'^/+|/+$'), '');
      final attachmentsFolder = '$folder/attachments';
      final dataFile = '$folder/sync_data.json';

      await client.ensureDirectory(folder);
      await client.ensureDirectory(attachmentsFolder);

      // 1. Load local state (including soft-deleted rows)
      final db = DatabaseService.instance;
      final localLists = await db.getAllLists(includeDeleted: true);
      final localTasks = await db.getAllTasks(includeDeleted: true);
      final localSubtasks = await db.getAllSubtasks(includeDeleted: true);
      final localAttachments = await db.getAllAttachments(includeDeleted: true);

      // 2. Download remote JSON snapshot
      var remoteLists = <TaskList>[];
      var remoteTasks = <TaskItem>[];
      var remoteSubtasks = <SubtaskItem>[];
      var remoteAttachments = <AttachmentItem>[];

      final remoteBytes = await client.downloadBytes(dataFile);
      if (remoteBytes != null && remoteBytes.isNotEmpty) {
        final decoded =
            jsonDecode(utf8.decode(remoteBytes)) as Map<String, dynamic>;
        remoteLists = (decoded['lists'] as List<dynamic>? ?? [])
            .map((e) => TaskList.fromJson(e as Map<String, dynamic>))
            .toList();
        remoteTasks = (decoded['tasks'] as List<dynamic>? ?? [])
            .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
            .toList();
        remoteSubtasks = (decoded['subtasks'] as List<dynamic>? ?? [])
            .map((e) => SubtaskItem.fromJson(e as Map<String, dynamic>))
            .toList();
        remoteAttachments = (decoded['attachments'] as List<dynamic>? ?? [])
            .map((e) => AttachmentItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      // 3. Merge via Last-Write-Wins
      final mergedLists = mergeByUpdatedAt<TaskList>(
        local: localLists,
        remote: remoteLists,
        getId: (e) => e.id,
        getUpdatedAt: (e) => e.updatedAt,
      );
      final mergedTasks = mergeByUpdatedAt<TaskItem>(
        local: localTasks,
        remote: remoteTasks,
        getId: (e) => e.id,
        getUpdatedAt: (e) => e.updatedAt,
      );
      final mergedSubtasks = mergeByUpdatedAt<SubtaskItem>(
        local: localSubtasks,
        remote: remoteSubtasks,
        getId: (e) => e.id,
        getUpdatedAt: (e) => e.updatedAt,
      );
      final mergedAttachments = mergeByUpdatedAt<AttachmentItem>(
        local: localAttachments,
        remote: remoteAttachments,
        getId: (e) => e.id,
        getUpdatedAt: (e) => e.updatedAt,
      );

      // 4. Sync attachment binaries
      final attachmentSvc = AttachmentService.instance;
      var uploaded = 0;
      var downloaded = 0;

      for (final att in mergedAttachments) {
        final remotePath = '$attachmentsFolder/${att.remoteName}';
        if (att.isDeleted) {
          await attachmentSvc.deleteLocalFile(att.remoteName);
          continue;
        }
        final localFile = await attachmentSvc.getLocalFile(att.remoteName);
        if (await localFile.exists()) {
          final hasRemote = await client.exists(remotePath);
          if (!hasRemote) {
            final bytes = await localFile.readAsBytes();
            await client.uploadBytes(remotePath, bytes);
            uploaded++;
          }
        } else {
          final bytes = await client.downloadBytes(remotePath);
          if (bytes != null) {
            await attachmentSvc.saveDownloadedBytes(att.remoteName, bytes);
            downloaded++;
          }
        }
      }

      // 5. Save merged metadata locally
      await db.applySyncedData(
        lists: mergedLists,
        tasks: mergedTasks,
        subtasks: mergedSubtasks,
        attachments: mergedAttachments,
      );

      // 6. Upload merged JSON snapshot to WebDAV
      final payload = {
        'version': 1,
        'syncedAt': DateTime.now().toUtc().millisecondsSinceEpoch,
        'lists': mergedLists.map((e) => e.toJson()).toList(),
        'tasks': mergedTasks.map((e) => e.toJson()).toList(),
        'subtasks': mergedSubtasks.map((e) => e.toJson()).toList(),
        'attachments': mergedAttachments.map((e) => e.toJson()).toList(),
      };
      final jsonBytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
      await client.uploadBytes(
        dataFile,
        jsonBytes,
        contentType: 'application/json; charset=utf-8',
      );

      final now = DateTime.now();
      await SettingsService.instance.updateLastSyncAt(now);

      final extra = (uploaded > 0 || downloaded > 0)
          ? '（上传附件 $uploaded 个，下载附件 $downloaded 个）'
          : '';
      return SyncResult(
        success: true,
        message: '同步成功$extra',
        uploadedAttachments: uploaded,
        downloadedAttachments: downloaded,
        syncedAt: now,
      );
    } catch (e) {
      return SyncResult(
        success: false,
        message: '同步失败：$e',
        syncedAt: DateTime.now(),
      );
    } finally {
      client.close();
    }
  }
}
