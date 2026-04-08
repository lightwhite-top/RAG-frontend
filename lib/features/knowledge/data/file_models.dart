/// `GET /files/mine`、`GET /files/global` 返回的 `KnowledgeFileItem`（§8.4）。
class KnowledgeFileItem {
  const KnowledgeFileItem({
    required this.fileId,
    this.uploaderUserId,
    required this.originalFilename,
    this.contentType,
    required this.size,
    this.storageKey,
    this.fileUrl,
    this.storageProvider,
    this.visibilityScope,
    this.chunkCount,
    this.uploadedAt,
    this.updatedAt,
  });

  final String fileId;
  final String? uploaderUserId;
  final String originalFilename;
  final String? contentType;
  final int size;
  final String? storageKey;
  final String? fileUrl;
  final String? storageProvider;
  final String? visibilityScope;
  final int? chunkCount;
  final DateTime? uploadedAt;
  final DateTime? updatedAt;

  factory KnowledgeFileItem.fromJson(Map<String, dynamic> json) {
    return KnowledgeFileItem(
      fileId: json['file_id']?.toString() ?? '',
      uploaderUserId: json['uploader_user_id']?.toString(),
      originalFilename: json['original_filename'] as String? ?? '',
      contentType: json['content_type'] as String?,
      size: _asInt(json['size']),
      storageKey: json['storage_key'] as String?,
      fileUrl: json['file_url'] as String?,
      storageProvider: json['storage_provider'] as String?,
      visibilityScope: json['visibility_scope'] as String?,
      chunkCount: json['chunk_count'] != null ? _asInt(json['chunk_count']) : null,
      uploadedAt: _parseDate(json['uploaded_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }
}

/// `data` 段：列表 + 可选 `meta`（分页等）。
class KnowledgeFileListData {
  const KnowledgeFileListData({
    required this.items,
    this.meta,
  });

  final List<KnowledgeFileItem> items;
  final Map<String, dynamic>? meta;

  factory KnowledgeFileListData.fromSuccessData(Map<String, dynamic> data) {
    final raw = data['items'] as List<dynamic>? ?? [];
    final items = raw
        .map((e) => KnowledgeFileItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = data['meta'] as Map<String, dynamic>?;
    return KnowledgeFileListData(items: items, meta: meta);
  }
}

int _asInt(Object? v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse(v.toString()) ?? 0;
}

DateTime? _parseDate(Object? v) {
  if (v is String) return DateTime.tryParse(v);
  return null;
}
