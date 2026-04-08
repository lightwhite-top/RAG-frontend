import '../domain/auth_models.dart';
import 'auth_repository.dart';

class AuthRepositoryMock implements AuthRepository {
  @override
  Future<RegisterCodeResult> sendRegisterVerificationCode(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return RegisterCodeResult(
      expiresIn: 300,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      resendAfter: 60,
    );
  }

  @override
  Future<RegisterResult> register(RegisterRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return RegisterResult(
      user: AuthUser(
        id: 'mock_id',
        email: request.email,
        username: request.username,
        role: 'admin',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<AuthResult> login(LoginRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return AuthResult(
      accessToken: 'mock_access_token',
      user: AuthUser(
        id: 'mock_id',
        email: request.email,
        username: '演示用户',
        role: 'admin',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthResult?> refresh({required String refreshToken}) async {
    return AuthResult(
      accessToken: 'mock_access_token_refreshed',
      user: AuthUser(
        id: 'mock_id',
        email: 'mock@example.com',
        username: '演示用户',
        role: 'admin',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }
}
