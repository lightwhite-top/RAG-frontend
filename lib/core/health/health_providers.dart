import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_provider.dart';
import 'health_models.dart';
import 'health_repository.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(dio: ref.watch(dioProvider));
});

/// 定时轮询 `GET /`（默认 30s），与存活检查并行，供展示文档地址等元信息。
final serviceInfoProvider =
    NotifierProvider<ServiceInfoNotifier, AsyncValue<ServiceInfoData?>>(
  ServiceInfoNotifier.new,
);

class ServiceInfoNotifier extends Notifier<AsyncValue<ServiceInfoData?>> {
  static const Duration _interval = Duration(seconds: 30);

  Timer? _timer;

  @override
  AsyncValue<ServiceInfoData?> build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    Future.microtask(() => _poll(isInitial: true));
    _timer = Timer.periodic(_interval, (_) => _poll(isInitial: false));
    return const AsyncValue.loading();
  }

  Future<void> _poll({required bool isInitial}) async {
    if (isInitial) {
      state = const AsyncValue.loading();
    }
    try {
      final data = await ref.read(healthRepositoryProvider).getServiceInfo();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refreshNow() => _poll(isInitial: true);
}

/// 定时轮询 `/health/live`（默认 30s），供全局展示与能力开关。
final healthLiveProvider =
    NotifierProvider<HealthLiveNotifier, AsyncValue<HealthLiveData?>>(
  HealthLiveNotifier.new,
);

class HealthLiveNotifier extends Notifier<AsyncValue<HealthLiveData?>> {
  static const Duration _interval = Duration(seconds: 30);

  Timer? _timer;

  @override
  AsyncValue<HealthLiveData?> build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    Future.microtask(() => _poll(isInitial: true));
    _timer = Timer.periodic(_interval, (_) => _poll(isInitial: false));
    return const AsyncValue.loading();
  }

  Future<void> _poll({required bool isInitial}) async {
    if (isInitial) {
      state = const AsyncValue.loading();
    }
    try {
      final data = await ref.read(healthRepositoryProvider).getLive();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// 手动立即刷新（可选给 UI 下拉用）。
  Future<void> refreshNow() => _poll(isInitial: true);
}

/// `true` 表示当前探测到后端可用，可开放上传/对话等能力。
final isBackendHealthyProvider = Provider<bool>((ref) {
  final async = ref.watch(healthLiveProvider);
  return async.maybeWhen(
    data: (d) => d != null && _isLiveStatusOk(d.status),
    orElse: () => false,
  );
});

bool _isLiveStatusOk(String status) {
  final s = status.trim().toLowerCase();
  if (s.isEmpty) return true;
  if (s.contains('down') ||
      s.contains('unhealthy') ||
      s.contains('error') ||
      s == 'false') {
    return false;
  }
  return true;
}
