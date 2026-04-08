import 'upload_task_models.dart';

/// `POST /files/upload` 成功响应（§8.4）：多为 **202**，`data` 含 `file_count`、`tasks`。
class UploadFilesResult {
  const UploadFilesResult({
    required this.message,
    required this.fileCount,
    required this.files,
    required this.tasks,
    required this.requestId,
  });

  final String message;
  final int fileCount;
  /// 兼容旧字段名或直返文件列表。
  final List<UploadedFileItem> files;
  final List<UploadTaskItem> tasks;
  final String requestId;

  factory UploadFilesResult.fromSuccessJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const FormatException('缺少 data');
    }
    final taskRaw = data['tasks'] as List<dynamic>? ?? [];
    final tasks = taskRaw
        .map((e) => UploadTaskItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final rawList = data['files'] as List<dynamic>? ?? [];
    final files = rawList
        .map((e) => UploadedFileItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return UploadFilesResult(
      message: json['message'] as String? ?? '',
      fileCount: data['file_count'] as int? ?? tasks.length,
      files: files,
      tasks: tasks,
      requestId: json['request_id'] as String? ?? '',
    );
  }
}

class UploadedFileItem {
  const UploadedFileItem({
    required this.fileId,
    required this.originalFilename,
    this.contentType,
    required this.size,
    required this.storageKey,
    required this.chunkCount,
    this.uploadedAt,
  });

  final String fileId;
  final String originalFilename;
  final String? contentType;
  final int size;
  final String storageKey;
  final int chunkCount;
  final DateTime? uploadedAt;

  factory UploadedFileItem.fromJson(Map<String, dynamic> json) {
    return UploadedFileItem(
      fileId: json['file_id'] as String? ?? '',
      originalFilename: json['original_filename'] as String? ?? '',
      contentType: json['content_type'] as String?,
      size: _asInt(json['size']),
      storageKey: json['storage_key'] as String? ?? '',
      chunkCount: _asInt(json['chunk_count']),
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.tryParse(json['uploaded_at'] as String)
          : null,
    );
  }
}

int _asInt(Object? v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse(v.toString()) ?? 0;
}
