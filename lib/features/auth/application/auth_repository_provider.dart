import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/dio_provider.dart';
import '../data/auth_repository.dart';
import '../data/auth_repository_dio.dart';
import '../data/auth_repository_mock.dart';

/// 认证数据层：默认 **真实 Dio**（`/auth/register/code` 等会发请求）。
/// 无后端本地演示时加：`--dart-define=USE_MOCK_AUTH=true`。
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return AuthRepositoryMock();
  }
  return AuthRepositoryDio(dio: ref.watch(dioProvider));
});
