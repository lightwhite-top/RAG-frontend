import 'package:dio/dio.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/success_envelope.dart';
import '../../auth/domain/auth_models.dart';
import 'admin_user_models.dart';
import 'admin_users_repository.dart';

class DioAdminUsersRepository implements AdminUsersRepository {
  DioAdminUsersRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<AuthUser> createUser(AdminCreateUserRequest body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
        data: body.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return AuthUser.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> deleteUser(String userId) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.adminUserById(userId),
      );
      unwrapSuccessEnvelope(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AuthUser> getUser(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminUserById(userId),
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return AuthUser.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AdminUserListData> listUsers({
    String? q,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
      };
      if (q != null && q.isNotEmpty) {
        queryParameters['q'] = q;
      }
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminUsers,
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
      return AdminUserListData.fromSuccessData(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AuthUser> updateUser(String userId, AdminUpdateUserRequest body) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.adminUserById(userId),
        data: body.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return AuthUser.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
