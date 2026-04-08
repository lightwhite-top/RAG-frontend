import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/health/health_providers.dart';
import '../../core/theme/app_colors.dart';

/// 顶栏右侧：与原型 `.chip.accent` / `.chip.muted` 一致的服务状态胶囊。
class HealthToolbarChips extends ConsumerWidget {
  const HealthToolbarChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthy = ref.watch(isBackendHealthyProvider);
    final live = ref.watch(healthLiveProvider);

    final label = live.maybeWhen(
      data: (d) => d != null ? '服务在线 · ${d.status}' : '服务状态未知',
      loading: () => '检查服务…',
      error: (_, __) => '服务不可用',
      orElse: () => '检查服务…',
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Chip(
          accent: healthy,
          label: label,
          onTap: () async {
            await Future.wait<void>([
              ref.read(healthLiveProvider.notifier).refreshNow(),
              ref.read(serviceInfoProvider.notifier).refreshNow(),
            ]);
          },
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.accent,
    required this.label,
    this.onTap,
  });

  final bool accent;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent
          ? AppColors.accentSoft
          : const Color(0x0A14121A),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: accent
                  ? AppColors.blue500.withValues(alpha: 0.35)
                  : AppColors.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: accent ? AppColors.blue700 : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
