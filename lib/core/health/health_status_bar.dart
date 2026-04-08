import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import 'health_providers.dart';

/// 顶部存活状态条：轮询结果与简要元信息。
class HealthStatusBar extends ConsumerWidget {
  const HealthStatusBar({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    await Future.wait<void>([
      ref.read(healthLiveProvider.notifier).refreshNow(),
      ref.read(serviceInfoProvider.notifier).refreshNow(),
    ]);
  }

  Future<void> _openDocsUrl(String raw) async {
    final s = raw.trim();
    if (s.isEmpty) return;

    Uri? uri = Uri.tryParse(s);
    if (uri != null &&
        uri.hasScheme &&
        (uri.isScheme('http') || uri.isScheme('https'))) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    // 后端常返回相对路径，如 `/docs`，需拼到 BASE_URL 上。
    final base = AppConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final resolved = s.startsWith('/') ? Uri.parse('$base$s') : Uri.parse('$base/$s');
    if (!resolved.hasScheme ||
        !(resolved.isScheme('http') || resolved.isScheme('https'))) {
      return;
    }
    await launchUrl(resolved, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(healthLiveProvider);
    final serviceAsync = ref.watch(serviceInfoProvider);
    final healthy = ref.watch(isBackendHealthyProvider);
    final docsUrl = serviceAsync.maybeWhen(
      data: (d) => d?.docsUrl.trim() ?? '',
      orElse: () => '',
    );
    final hasDocs = docsUrl.isNotEmpty;

    return Material(
      color: healthy
          ? Colors.green.shade50
          : Colors.orange.shade50,
      child: InkWell(
        onTap: () => _refreshAll(ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(
                healthy ? Icons.check_circle : Icons.warning_amber_rounded,
                size: 18,
                color: healthy ? Colors.green.shade800 : Colors.orange.shade900,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: async.when(
                  data: (d) {
                    if (d == null) {
                      return const Text(
                        '服务状态未知',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      );
                    }
                    return Text(
                      '${d.service} · ${d.environment} · v${d.version} · ${d.status}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                  loading: () => const Text(
                    '正在检查服务存活…',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  error: (e, _) => Text(
                    '服务不可用：$e',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red.shade800,
                    ),
                  ),
                ),
              ),
              if (hasDocs)
                IconButton(
                  icon: const Icon(Icons.menu_book_outlined, size: 20),
                  color: AppColors.primaryDark,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  tooltip: '打开 API 文档',
                  onPressed: () => _openDocsUrl(docsUrl),
                ),
              const Text(
                '点按刷新',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
