/// `GET /search/chunks` 的 `ChunkSearchResponse`（§8.5）。
class ChunkSearchResponse {
  const ChunkSearchResponse({
    required this.query,
    this.size,
    required this.hits,
  });

  final String query;
  final int? size;
  final List<ChunkSearchHitItem> hits;

  factory ChunkSearchResponse.fromSuccessData(Map<String, dynamic> data) {
    final raw = data['hits'] as List<dynamic>? ?? [];
    return ChunkSearchResponse(
      query: data['query'] as String? ?? '',
      size: data['size'] != null ? _i(data['size']) : null,
      hits: raw
          .map((e) => ChunkSearchHitItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ChunkSearchHitItem {
  const ChunkSearchHitItem({
    required this.chunkId,
    required this.fileId,
    required this.content,
    this.score,
    this.mergedTerms,
    this.sourceFilename,
    this.storageKey,
    this.chunkIndex,
    this.charCount,
  });

  final String chunkId;
  final String fileId;
  final String content;
  final double? score;
  final List<String>? mergedTerms;
  final String? sourceFilename;
  final String? storageKey;
  final int? chunkIndex;
  final int? charCount;

  factory ChunkSearchHitItem.fromJson(Map<String, dynamic> json) {
    final terms = json['merged_terms'];
    return ChunkSearchHitItem(
      chunkId: json['chunk_id']?.toString() ?? '',
      fileId: json['file_id']?.toString() ?? '',
      content: json['content'] as String? ?? '',
      score: (json['score'] is num) ? (json['score'] as num).toDouble() : null,
      mergedTerms: terms is List
          ? terms.map((e) => e.toString()).toList()
          : null,
      sourceFilename: json['source_filename'] as String?,
      storageKey: json['storage_key'] as String?,
      chunkIndex: json['chunk_index'] != null ? _i(json['chunk_index']) : null,
      charCount: json['char_count'] != null ? _i(json['char_count']) : null,
    );
  }
}

int _i(Object? v) {
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse('$v') ?? 0;
}
