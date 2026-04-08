import 'package:dio/dio.dart';

import '../api/api_endpoints.dart';
import '../network/api_exception.dart';
import 'health_models.dart';

/// 存活检查：`GET /health/live`；根路径服务信息：`GET /`。
class HealthRepository {
  HealthRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  /// 根路径服务信息（环境探活与调试）。
  Future<ServiceInfoData> getServiceInfo() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.root);

      final data = response.data;
      if (data == null) {
        throw ApiException(message: '空响应');
      }

      final state = data['state'] as String?;
      if (state == 'error') {
        throw ApiException.fromEnvelope(data);
      }
      if (state != 'success') {
        throw ApiException(
          message: data['message'] as String? ?? '未知状态: $state',
        );
      }

      try {
        return ServiceInfoData.fromSuccessJson(data);
      } on FormatException catch (e) {
        throw ApiException(
          message: e.message,
          requestId: data['request_id'] as String?,
        );
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<HealthLiveData> getLive() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.healthLive);

      final data = response.data;
      if (data == null) {
        throw ApiException(message: '空响应');
      }

      final state = data['state'] as String?;
      if (state == 'error') {
        throw ApiException.fromEnvelope(data);
      }
      if (state != 'success') {
        throw ApiException(
          message: data['message'] as String? ?? '未知状态: $state',
        );
      }

      try {
        return HealthLiveData.fromSuccessJson(data);
      } on FormatException catch (e) {
        throw ApiException(
          message: e.message,
          requestId: data['request_id'] as String?,
        );
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
