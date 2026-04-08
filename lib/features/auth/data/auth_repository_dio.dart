import 'package:dio/dio.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../domain/auth_models.dart';
import 'auth_repository.dart';

class AuthRepositoryDio implements AuthRepository {
  AuthRepositoryDio({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<RegisterCodeResult> sendRegisterVerificationCode(String email) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authRegisterCode,
        data: {'email': email.trim()},
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = _ensureSuccess(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        return const RegisterCodeResult();
      }
      return RegisterCodeResult(
        expiresIn: data['expires_in'] as int?,
        expiresAt: _parseDate(data['expires_at']),
        resendAfter: data['resend_after'] as int?,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<RegisterResult> register(RegisterRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authRegister,
        data: request.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = _ensureSuccess(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '注册响应缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return RegisterResult(user: AuthUser.fromJson(data));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<AuthResult> login(LoginRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authLogin,
        data: request.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      );
      final root = _ensureSuccess(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '登录响应缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      final access = data['access_token'] as String?;
      if (access == null || access.isEmpty) {
        throw ApiException(
          message: root['message'] as String? ?? '响应中无 access_token',
          requestId: root['request_id'] as String?,
        );
      }
      final userRaw = data['user'];
      AuthUser? user;
      if (userRaw is Map<String, dynamic>) {
        user = AuthUser.fromJson(userRaw);
      }
      return AuthResult(
        accessToken: access,
        tokenType: data['token_type'] as String?,
        expiresAt: _parseDate(data['expires_at']),
        user: user,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> logout() async {
    // §8.8：OpenAPI 中通常无 `POST /auth/logout`；登出由上层清理 Token，此处不发请求。
  }

  @override
  Future<AuthResult?> refresh({required String refreshToken}) async {
    // §8.8：`POST /auth/refresh` 若后端未提供则无法换票；返回 null 由上层处理（如跳转登录）。
    return null;
  }

  Map<String, dynamic> _ensureSuccess(Map<String, dynamic>? root) {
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

  static DateTime? _parseDate(Object? v) {
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}
