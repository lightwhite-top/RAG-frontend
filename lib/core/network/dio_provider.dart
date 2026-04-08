import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/auth/domain/auth_models.dart';
import '../config/app_config.dart';

final dioProvider = Provider<Dio>((ref) {
  var base = AppConfig.baseUrl;
  if (base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  final dio = Dio(
    BaseOptions(
      baseUrl: base,
      connectTimeout: const Duration(seconds: 120),
      receiveTimeout: const Duration(seconds: 120),
      headers: {'Accept': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final auth = ref.read(authNotifierProvider);
        final token = auth.accessTokenOrNull;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  ref.onDispose(dio.close);

  return dio;
});
