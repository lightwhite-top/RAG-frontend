import 'package:dio/dio.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../domain/user_models.dart';
import 'user_repository.dart';

class UserRepositoryDio implements UserRepository {
  UserRepositoryDio({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Map<String, dynamic> _unwrap(Map<String, dynamic>? root) {
    if (root == null) throw ApiException(message: '空响应');
    final state = root['state'] as String?;
    if (state == 'error') {
      throw ApiException.fromEnvelope(root);
    }
    if (state != null && state != 'success') {
      throw ApiException(
        message: root['message'] as String? ?? '未知状态: $state',
        requestId: root['request_id'] as String?,
      );
    }
    return root;
  }

  @override
  Future<UserProfile> getMe() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.authMe);
      final root = _unwrap(res.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return UserProfile.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UserProfile> updateUsername(String username) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.authMe,
        data: {'username': username.trim()},
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = _unwrap(res.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return UserProfile.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.authPassword,
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
        options: Options(contentType: Headers.jsonContentType),
      );
      _unwrap(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<List<UserSessionDevice>> listSessions() async {
    return [];
  }

  @override
  Future<void> revokeSession(String sessionId) async {}

  @override
  Future<void> revokeOtherSessions() async {}

  @override
  Future<void> requestAccountDeletion() async {}
}
