class AttachmentItem {
  final String id;
  final String taskId;
  final String fileName;
  final String remoteName;
  final int fileSize;
  final bool isImage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  const AttachmentItem({
    required this.id,
    required this.taskId,
    required this.fileName,
    required this.remoteName,
    required this.fileSize,
    required this.isImage,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  static bool detectIsImage(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.bmp');
  }

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  AttachmentItem copyWith({
    String? id,
    String? taskId,
    String? fileName,
    String? remoteName,
    int? fileSize,
    bool? isImage,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return AttachmentItem(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      fileName: fileName ?? this.fileName,
      remoteName: remoteName ?? this.remoteName,
      fileSize: fileSize ?? this.fileSize,
      isImage: isImage ?? this.isImage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'file_name': fileName,
      'remote_name': remoteName,
      'file_size': fileSize,
      'is_image': isImage ? 1 : 0,
      'created_at': createdAt.toUtc().millisecondsSinceEpoch,
      'updated_at': updatedAt.toUtc().millisecondsSinceEpoch,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  factory AttachmentItem.fromMap(Map<String, dynamic> map) {
    return AttachmentItem(
      id: map['id'] as String,
      taskId: map['task_id'] as String,
      fileName: map['file_name'] as String,
      remoteName: map['remote_name'] as String,
      fileSize: map['file_size'] as int? ?? 0,
      isImage: (map['is_image'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        map['updated_at'] as int,
        isUtc: true,
      ),
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'taskId': taskId,
        'fileName': fileName,
        'remoteName': remoteName,
        'fileSize': fileSize,
        'isImage': isImage,
        'createdAt': createdAt.toUtc().millisecondsSinceEpoch,
        'updatedAt': updatedAt.toUtc().millisecondsSinceEpoch,
        'isDeleted': isDeleted,
      };

  factory AttachmentItem.fromJson(Map<String, dynamic> json) {
    return AttachmentItem(
      id: json['id'] as String,
      taskId: json['taskId'] as String,
      fileName: json['fileName'] as String,
      remoteName: json['remoteName'] as String,
      fileSize: json['fileSize'] as int? ?? 0,
      isImage: json['isImage'] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt'] as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        json['updatedAt'] as int,
        isUtc: true,
      ),
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }
}
