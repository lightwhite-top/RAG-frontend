import 'search_models.dart';

/// `GET /search/chunks`（§8.5）。
abstract class SearchRepository {
  Future<ChunkSearchResponse> searchChunks({
    required String q,
    int? size,
  });
}
