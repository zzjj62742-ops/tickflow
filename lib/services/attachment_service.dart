import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/attachment_item.dart';

class AttachmentService {
  AttachmentService._();
  static final AttachmentService instance = AttachmentService._();

  final _uuid = const Uuid();
  Directory? _attachmentsDir;

  Future<Directory> getAttachmentsDir() async {
    if (_attachmentsDir != null && await _attachmentsDir!.exists()) {
      return _attachmentsDir!;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'TickFlow', 'attachments'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _attachmentsDir = dir;
    return dir;
  }

  Future<File> getLocalFile(String remoteName) async {
    final dir = await getAttachmentsDir();
    return File(p.join(dir.path, remoteName));
  }

  Future<List<AttachmentItem>> pickAttachments({
    required String taskId,
    bool imagesOnly = false,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: imagesOnly ? FileType.image : FileType.any,
    );
    if (result == null || result.files.isEmpty) return [];

    final dir = await getAttachmentsDir();
    final created = <AttachmentItem>[];

    for (final picked in result.files) {
      final srcPath = picked.path;
      if (srcPath == null) continue;
      final srcFile = File(srcPath);
      if (!await srcFile.exists()) continue;

      final id = _uuid.v4();
      final ext = p.extension(picked.name).toLowerCase();
      final safeExt = ext.length <= 10 ? ext : '';
      final remoteName = '$id$safeExt';
      final destFile = File(p.join(dir.path, remoteName));
      await srcFile.copy(destFile.path);

      final size = await destFile.length();
      final now = DateTime.now().toUtc();
      created.add(
        AttachmentItem(
          id: id,
          taskId: taskId,
          fileName: picked.name,
          remoteName: remoteName,
          fileSize: size,
          isImage: AttachmentItem.detectIsImage(picked.name),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    return created;
  }

  Future<List<AttachmentItem>> addFilesFromPaths({
    required String taskId,
    required List<String> paths,
  }) async {
    if (paths.isEmpty) return [];
    final dir = await getAttachmentsDir();
    final created = <AttachmentItem>[];

    for (final srcPath in paths) {
      final srcFile = File(srcPath);
      if (!await srcFile.exists()) continue;

      final originalName = p.basename(srcPath);
      final id = _uuid.v4();
      final ext = p.extension(originalName).toLowerCase();
      final safeExt = ext.length <= 10 ? ext : '';
      final remoteName = '$id$safeExt';
      final destFile = File(p.join(dir.path, remoteName));
      await srcFile.copy(destFile.path);

      final size = await destFile.length();
      final now = DateTime.now().toUtc();
      created.add(
        AttachmentItem(
          id: id,
          taskId: taskId,
          fileName: originalName,
          remoteName: remoteName,
          fileSize: size,
          isImage: AttachmentItem.detectIsImage(originalName),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    return created;
  }

  Future<AttachmentItem?> pasteImageFromWindowsClipboard({
    required String taskId,
  }) async {
    if (!Platform.isWindows) return null;
    final dir = await getAttachmentsDir();
    final id = _uuid.v4();
    final remoteName = '$id.png';
    final destPath = p.join(dir.path, remoteName);
    final escapedPath = destPath.replaceAll("'", "''");

    final psScript = '''
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if ([System.Windows.Forms.Clipboard]::ContainsImage()) {
  \$img = [System.Windows.Forms.Clipboard]::GetImage()
  if (\$null -ne \$img) {
    \$img.Save('$escapedPath', [System.Drawing.Imaging.ImageFormat]::Png)
    \$img.Dispose()
    Write-Output 'SAVED'
  }
}
''';

    try {
      final res = await Process.run(
        'powershell',
        ['-NoProfile', '-Sta', '-WindowStyle', 'Hidden', '-Command', psScript],
      );
      if (res.exitCode != 0 || !res.stdout.toString().contains('SAVED')) {
        return null;
      }
      final file = File(destPath);
      if (!await file.exists()) return null;
      final size = await file.length();
      final now = DateTime.now().toUtc();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      return AttachmentItem(
        id: id,
        taskId: taskId,
        fileName: '截图_$stamp.png',
        remoteName: remoteName,
        fileSize: size,
        isImage: true,
        createdAt: now,
        updatedAt: now,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDownloadedBytes(String remoteName, Uint8List bytes) async {
    final file = await getLocalFile(remoteName);
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<void> deleteLocalFile(String remoteName) async {
    final file = await getLocalFile(remoteName);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<OpenResult> openAttachment(AttachmentItem item) async {
    final file = await getLocalFile(item.remoteName);
    if (!await file.exists()) {
      return OpenResult(type: ResultType.fileNotFound, message: '文件尚未同步到本地');
    }
    return OpenFilex.open(file.path);
  }
}
