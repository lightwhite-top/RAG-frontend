import '../domain/auth_models.dart';

/// 认证接口：与 `POST /auth/login`、`/auth/register`、`/auth/register/code` 等对齐。
abstract class AuthRepository {
  /// `POST /auth/register/code`
  Future<RegisterCodeResult> sendRegisterVerificationCode(String email);

  /// `POST /auth/register`
  Future<RegisterResult> register(RegisterRequest request);

  /// `POST /auth/login`
  Future<AuthResult> login(LoginRequest request);

  Future<void> logout();

  Future<AuthResult?> refresh({required String refreshToken});
}
