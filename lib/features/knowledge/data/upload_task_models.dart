/// `UploadTaskItem`（§8.4）：上传任务状态与结果。
class UploadTaskItem {
  const UploadTaskItem({
    required this.taskId,
    this.status,
    this.stage,
    this.originalFilename,
    this.contentType,
    this.size,
    this.fileId,
    this.chunkCount,
    this.deduplicated,
    this.replaced,
    this.titleUpdated,
    this.errorCode,
    this.errorMessage,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  final String taskId;
  final String? status;
  final String? stage;
  final String? originalFilename;
  final String? contentType;
  final int? size;
  final String? fileId;
  final int? chunkCount;
  final bool? deduplicated;
  final bool? replaced;
  final bool? titleUpdated;
  final String? errorCode;
  final String? errorMessage;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  factory UploadTaskItem.fromJson(Map<String, dynamic> json) {
    return UploadTaskItem(
      taskId: json['task_id']?.toString() ?? '',
      status: json['status'] as String?,
      stage: json['stage'] as String?,
      originalFilename: json['original_filename'] as String?,
      contentType: json['content_type'] as String?,
      size: json['size'] != null ? _i(json['size']) : null,
      fileId: json['file_id']?.toString(),
      chunkCount: json['chunk_count'] != null ? _i(json['chunk_count']) : null,
      deduplicated: json['deduplicated'] as bool?,
      replaced: json['replaced'] as bool?,
      titleUpdated: json['title_updated'] as bool?,
      errorCode: json['error_code'] as String?,
      errorMessage: json['error_message'] as String?,
      createdAt: _d(json['created_at']),
      updatedAt: _d(json['updated_at']),
      completedAt: _d(json['completed_at']),
    );
  }

  static int _i(Object? v) {
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse('$v') ?? 0;
  }

  static DateTime? _d(Object? v) {
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

class UploadTaskListData {
  const UploadTaskListData({
    required this.taskCount,
    required this.tasks,
    this.meta,
  });

  final int taskCount;
  final List<UploadTaskItem> tasks;
  final Map<String, dynamic>? meta;

  factory UploadTaskListData.fromSuccessData(Map<String, dynamic> data) {
    final raw = data['tasks'] as List<dynamic>? ?? [];
    final tasks = raw
        .map((e) => UploadTaskItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return UploadTaskListData(
      taskCount: data['task_count'] as int? ?? tasks.length,
      tasks: tasks,
      meta: data['meta'] as Map<String, dynamic>?,
    );
  }
}
