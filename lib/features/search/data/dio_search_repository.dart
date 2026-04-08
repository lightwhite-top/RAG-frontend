import 'package:dio/dio.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/success_envelope.dart';
import 'search_models.dart';
import 'search_repository.dart';

class DioSearchRepository implements SearchRepository {
  DioSearchRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<ChunkSearchResponse> searchChunks({
    required String q,
    int? size,
  }) async {
    try {
      final queryParameters = <String, dynamic>{'q': q};
      if (size != null) {
        queryParameters['size'] = size;
      }
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.searchChunks,
        queryParameters: queryParameters,
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return ChunkSearchResponse.fromSuccessData(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
