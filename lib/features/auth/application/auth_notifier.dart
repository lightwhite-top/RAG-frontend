import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/token_storage.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../user/application/user_providers.dart';
import '../../user/domain/user_models.dart';
import '../domain/auth_models.dart';
import 'auth_repository_provider.dart';

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future<void>.microtask(_restoreSession);
    return const AuthUnauthenticated();
  }

  Future<void> _restoreSession() async {
    final remember = await TokenStorage.readRememberMe();
    if (!remember) return;
    final t = await TokenStorage.readAccessToken();
    if (t == null || t.isEmpty) return;

    // 先置为已登录（仅 token），便于 Dio 拦截器附加 Authorization 再请求 getMe
    state = AuthAuthenticated(accessToken: t, user: null);

    if (!AppConfig.useMockAuth) {
      try {
        final profile = await ref.read(userRepositoryProvider).getMe();
        state = AuthAuthenticated(
          accessToken: t,
          user: _toAuthUser(profile),
        );
      } on ApiException {
        await TokenStorage.clearAll();
        state = const AuthUnauthenticated();
      }
    }
  }

  static AuthUser _toAuthUser(UserProfile p) {
    return AuthUser(
      id: p.id,
      email: p.email,
      username: p.username,
      role: p.role,
      createdAt: p.createdAt,
      updatedAt: p.updatedAt,
    );
  }

  Future<void> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.login(
      LoginRequest(email: email.trim(), password: password),
    );
    await _persist(result, rememberMe: rememberMe);
  }

  Future<RegisterCodeResult> sendRegisterVerificationCode(String email) async {
    final repo = ref.read(authRepositoryProvider);
    return repo.sendRegisterVerificationCode(email.trim());
  }

  Future<void> register({
    required String email,
    required String password,
    required String username,
    required String verificationCode,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    await repo.register(
      RegisterRequest(
        email: email.trim(),
        password: password,
        username: username.trim(),
        verificationCode: verificationCode.trim(),
      ),
    );
    await login(email: email, password: password, rememberMe: true);
  }

  Future<void> _persist(AuthResult result, {required bool rememberMe}) async {
    await TokenStorage.writeRememberMe(rememberMe);
    if (rememberMe) {
      await TokenStorage.writeAccessToken(result.accessToken);
      await TokenStorage.writeRefreshToken(null);
    } else {
      await TokenStorage.writeAccessToken(null);
      await TokenStorage.writeRefreshToken(null);
    }
    state = AuthAuthenticated(
      accessToken: result.accessToken,
      refreshToken: null,
      user: result.user,
    );
  }

  void setUser(AuthUser? user) {
    final s = state;
    if (s is! AuthAuthenticated) return;
    state = AuthAuthenticated(
      accessToken: s.accessToken,
      refreshToken: s.refreshToken,
      user: user,
    );
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    try {
      if (!AppConfig.useMockAuth) {
        await repo.logout();
      }
    } on ApiException {
      // 仍清理本地态
    } catch (_) {}
    await TokenStorage.clearAll();
    state = const AuthUnauthenticated();
  }
}
