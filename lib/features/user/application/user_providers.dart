import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../data/user_repository.dart';
import '../data/user_repository_dio.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryDio(dio: ref.watch(dioProvider));
});
