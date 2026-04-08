import 'package:shared_preferences/shared_preferences.dart';

/// 本地 Token 存取（轻量）；生产环境可替换为 [flutter_secure_storage]。
abstract final class TokenStorage {
  TokenStorage._();

  static const _kAccess = 'auth_access_token';
  static const _kRefresh = 'auth_refresh_token';
  static const _kRemember = 'auth_remember_me';

  static Future<String?> readAccessToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kAccess);
  }

  static Future<void> writeAccessToken(String? token) async {
    final p = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await p.remove(_kAccess);
    } else {
      await p.setString(_kAccess, token);
    }
  }

  static Future<String?> readRefreshToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kRefresh);
  }

  static Future<void> writeRefreshToken(String? token) async {
    final p = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await p.remove(_kRefresh);
    } else {
      await p.setString(_kRefresh, token);
    }
  }

  static Future<void> clearAll() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kAccess);
    await p.remove(_kRefresh);
    await p.remove(_kRemember);
  }

  static Future<bool> readRememberMe() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kRemember) ?? false;
  }

  static Future<void> writeRememberMe(bool remember) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kRemember, remember);
  }
}
