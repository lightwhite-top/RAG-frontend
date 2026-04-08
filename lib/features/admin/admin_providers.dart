import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/admin_users_repository.dart';
import 'data/dio_admin_users_repository.dart';

final adminUsersRepositoryProvider = Provider<AdminUsersRepository>((ref) {
  return DioAdminUsersRepository(dio: ref.watch(dioProvider));
});
