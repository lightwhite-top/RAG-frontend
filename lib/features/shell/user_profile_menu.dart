import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../auth/application/auth_notifier.dart';
import '../auth/domain/auth_models.dart';

/// 对齐 `docs/RAG` 中 `UserProfile.tsx` 的下拉菜单。
class UserProfileMenu extends ConsumerWidget {
  const UserProfileMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).userOrNull;
    final name = user?.username ?? '用户';
    final email = user?.email ?? '—';
    final avatarChar = name.isNotEmpty
        ? String.fromCharCode(name.runes.first)
        : '?';
    return PopupMenuButton<void>(
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.gray100),
      ),
      color: AppColors.white,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: AppColors.avatarGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.blue500.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                avatarChar,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              name,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.gray700,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.expand_more, size: 18, color: AppColors.gray400),
          ],
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem<void>(
          enabled: false,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.gray900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.gray500,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<void>(
          onTap: () {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.push(AppRoutes.settings);
            });
          },
          child: _row(Icons.person_outline, '个人信息'),
        ),
        PopupMenuItem<void>(
          onTap: () {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.push(AppRoutes.settings);
            });
          },
          child: _row(Icons.settings_outlined, '账号设置'),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<void>(
          onTap: () {
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              if (!context.mounted) return;
              await ref.read(authNotifierProvider.notifier).logout();
              if (!context.mounted) return;
              context.go(AppRoutes.login);
            });
          },
          child: Row(
            children: [
              Icon(Icons.logout, size: 16, color: AppColors.red500.withValues(alpha: 0.85)),
              const SizedBox(width: 10),
              Text(
                '退出登录',
                style: GoogleFonts.inter(fontSize: 14, color: AppColors.red600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.gray400),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 14, color: AppColors.gray700),
        ),
      ],
    );
  }
}
