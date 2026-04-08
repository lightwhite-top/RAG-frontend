import '../domain/user_models.dart';

/// 用户：`GET/PATCH /auth/me`、`PATCH /auth/password`。
abstract class UserRepository {
  Future<UserProfile> getMe();

  /// `PATCH /auth/me` — 仅支持更新 `username`。
  Future<UserProfile> updateUsername(String username);

  /// `PATCH /auth/password`
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<List<UserSessionDevice>> listSessions();

  Future<void> revokeSession(String sessionId);

  Future<void> revokeOtherSessions();

  Future<void> requestAccountDeletion();
}
