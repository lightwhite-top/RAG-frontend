/// `POST /auth/login`
class LoginRequest {
  const LoginRequest({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
      };
}

/// `POST /auth/register`
class RegisterRequest {
  const RegisterRequest({
    required this.email,
    required this.password,
    required this.username,
    required this.verificationCode,
  });

  final String email;
  final String password;
  final String username;
  final String verificationCode;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'username': username,
        'verification_code': verificationCode,
      };
}

/// `POST /auth/register/code` 成功时 data 段。
class RegisterCodeResult {
  const RegisterCodeResult({
    this.expiresIn,
    this.expiresAt,
    this.resendAfter,
  });

  final int? expiresIn;
  final DateTime? expiresAt;
  final int? resendAfter;
}

/// 登录成功：`data.access_token` + `data.user`
class AuthResult {
  const AuthResult({
    required this.accessToken,
    this.tokenType,
    this.expiresAt,
    this.user,
  });

  final String accessToken;
  final String? tokenType;
  final DateTime? expiresAt;
  final AuthUser? user;
}

/// 注册成功：`data` 为用户对象（无 JWT，需再 login 或走自动登录）。
class RegisterResult {
  const RegisterResult({required this.user});

  final AuthUser user;
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.username,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String email;
  final String username;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  static DateTime? _parseDate(Object? v) {
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

/// Riverpod 全局认证状态。
sealed class AuthState {
  const AuthState();
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({
    required this.accessToken,
    this.refreshToken,
    this.user,
  });

  final String accessToken;
  final String? refreshToken;
  final AuthUser? user;
}

extension AuthStateX on AuthState {
  bool get isAuthenticated => this is AuthAuthenticated;

  String? get accessTokenOrNull => switch (this) {
        AuthAuthenticated(:final accessToken) => accessToken,
        _ => null,
      };

  AuthUser? get userOrNull => switch (this) {
        AuthAuthenticated(:final user) => user,
        _ => null,
      };
}
