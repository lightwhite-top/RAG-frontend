import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import 'app_sidebar.dart';

/// 布局：左侧栏 260px + 主区（对齐 `docs/RAG` Dashboard）。
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSidebar(
            currentBranchIndex: navigationShell.currentIndex,
            onGoBranch: navigationShell.goBranch,
          ),
          Expanded(
            child: ClipRect(
              child: ColoredBox(
                color: AppColors.white,
                child: navigationShell,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension AppShellNavigation on BuildContext {
  void goChat() => go(AppRoutes.chat);
  void goKnowledge() => go(AppRoutes.knowledge);
  void goSearch() => go(AppRoutes.search);
}
