import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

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
  final bool dataChanged;
  final DateTime syncedAt;

  const SyncResult({
    required this.success,
    required this.message,
    this.uploadedAttachments = 0,
    this.downloadedAttachments = 0,
    this.dataChanged = false,
    required this.syncedAt,
  });
}

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  static const _kSyncedAttachmentsKey = 'webdav_synced_attachments_v1';
  static const _kCleanedDeletedAttachmentsKey =
      'webdav_cleaned_deleted_attachments_v1';
  final Set<String> _ensuredFolders = {};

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

  String _canonicalDigest({
    required List<TaskList> lists,
    required List<TaskItem> tasks,
    required List<SubtaskItem> subtasks,
    required List<AttachmentItem> attachments,
  }) {
    final sortedLists = [...lists]..sort((a, b) => a.id.compareTo(b.id));
    final sortedTasks = [...tasks]..sort((a, b) => a.id.compareTo(b.id));
    final sortedSubtasks = [...subtasks]..sort((a, b) => a.id.compareTo(b.id));
    final sortedAttachments = [...attachments]
      ..sort((a, b) => a.id.compareTo(b.id));

    return jsonEncode({
      'lists': sortedLists.map((e) => e.toJson()).toList(),
      'tasks': sortedTasks.map((e) => e.toJson()).toList(),
      'subtasks': sortedSubtasks.map((e) => e.toJson()).toList(),
      'attachments': sortedAttachments.map((e) => e.toJson()).toList(),
    });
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
      final folderCacheKey = '${config.serverUrl}|${config.username}|$folder';

      // Ensure remote directories only once per app session
      if (!_ensuredFolders.contains(folderCacheKey)) {
        await client.ensureDirectory(folder);
        await client.ensureDirectory(attachmentsFolder);
        _ensuredFolders.add(folderCacheKey);
      }

      // 1. Load local state (including soft-deleted rows)
      final db = DatabaseService.instance;
      final localLists = await db.getAllLists(includeDeleted: true);
      final localTasks = await db.getAllTasks(includeDeleted: true);
      final localSubtasks = await db.getAllSubtasks(includeDeleted: true);
      final localAttachments = await db.getAllAttachments(includeDeleted: true);

      final localDigest = _canonicalDigest(
        lists: localLists,
        tasks: localTasks,
        subtasks: localSubtasks,
        attachments: localAttachments,
      );

      // 2. Download remote JSON snapshot
      var remoteLists = <TaskList>[];
      var remoteTasks = <TaskItem>[];
      var remoteSubtasks = <SubtaskItem>[];
      var remoteAttachments = <AttachmentItem>[];
      var hasRemoteSnapshot = false;

      final remoteBytes = await client.downloadBytes(dataFile);
      if (remoteBytes != null && remoteBytes.isNotEmpty) {
        hasRemoteSnapshot = true;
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

      final remoteDigest = hasRemoteSnapshot
          ? _canonicalDigest(
              lists: remoteLists,
              tasks: remoteTasks,
              subtasks: remoteSubtasks,
              attachments: remoteAttachments,
            )
          : '';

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

      final mergedDigest = _canonicalDigest(
        lists: mergedLists,
        tasks: mergedTasks,
        subtasks: mergedSubtasks,
        attachments: mergedAttachments,
      );

      // 4. Sync attachment binaries (skip already-synced attachments via cache!)
      final prefs = await SharedPreferences.getInstance();
      final knownRemoteAttachments =
          (prefs.getStringList(_kSyncedAttachmentsKey) ?? []).toSet();
      final cleanedDeletedAttachments =
          (prefs.getStringList(_kCleanedDeletedAttachmentsKey) ?? []).toSet();
      var knownChanged = false;
      var cleanedChanged = false;

      final attachmentSvc = AttachmentService.instance;
      var uploaded = 0;
      var downloaded = 0;

      for (final att in mergedAttachments) {
        final remotePath = '$attachmentsFolder/${att.remoteName}';
        if (att.isDeleted) {
          await attachmentSvc.deleteLocalFile(att.remoteName);
          if (knownRemoteAttachments.remove(att.remoteName)) {
            knownChanged = true;
          }
          if (!cleanedDeletedAttachments.contains(att.remoteName)) {
            try {
              await client.delete(remotePath);
              cleanedDeletedAttachments.add(att.remoteName);
              cleanedChanged = true;
            } catch (_) {
              // Retry cleanup on next sync if transient network error occurs
            }
          }
          continue;
        }
        final localFile = await attachmentSvc.getLocalFile(att.remoteName);
        if (await localFile.exists()) {
          if (!knownRemoteAttachments.contains(att.remoteName)) {
            final hasRemote = await client.exists(remotePath);
            if (!hasRemote) {
              final bytes = await localFile.readAsBytes();
              await client.uploadBytes(remotePath, bytes);
              uploaded++;
            }
            knownRemoteAttachments.add(att.remoteName);
            knownChanged = true;
          }
        } else {
          final bytes = await client.downloadBytes(remotePath);
          if (bytes != null) {
            await attachmentSvc.saveDownloadedBytes(att.remoteName, bytes);
            downloaded++;
            if (knownRemoteAttachments.add(att.remoteName)) {
              knownChanged = true;
            }
          }
        }
      }

      if (knownChanged) {
        await prefs.setStringList(
          _kSyncedAttachmentsKey,
          knownRemoteAttachments.toList(),
        );
      }
      if (cleanedChanged) {
        await prefs.setStringList(
          _kCleanedDeletedAttachmentsKey,
          cleanedDeletedAttachments.toList(),
        );
      }

      // 5. Save merged metadata locally only if changed
      final localChanged = mergedDigest != localDigest;
      if (localChanged) {
        await db.applySyncedData(
          lists: mergedLists,
          tasks: mergedTasks,
          subtasks: mergedSubtasks,
          attachments: mergedAttachments,
        );
      }

      // 6. Upload merged JSON snapshot ONLY if remote is missing or differs
      final needUploadJson = !hasRemoteSnapshot || mergedDigest != remoteDigest;
      if (needUploadJson) {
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
      }

      final now = DateTime.now();
      await SettingsService.instance.updateLastSyncAt(now);

      final extra = (uploaded > 0 || downloaded > 0)
          ? '（上传附件 $uploaded 个，下载附件 $downloaded 个）'
          : (needUploadJson || localChanged ? '' : '（已是最新）');
      return SyncResult(
        success: true,
        message: '同步成功$extra',
        uploadedAttachments: uploaded,
        downloadedAttachments: downloaded,
        dataChanged: localChanged || uploaded > 0 || downloaded > 0,
        syncedAt: now,
      );
    } catch (e) {
      // Clear folder cache on error so next attempt re-verifies remote paths
      _ensuredFolders.clear();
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
