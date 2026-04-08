import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/auth/domain/auth_models.dart';
import '../../features/auth/login_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/admin/admin_users_screen.dart';
import '../../features/knowledge/knowledge_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/landing/landing_screen.dart';
import '../../features/shell/app_shell.dart';
import '../config/app_config.dart';

/// 路由路径常量，避免魔法字符串。
abstract final class AppRoutes {
  AppRoutes._();

  /// 营销落地页（登录前）。
  static const String landing = '/';

  static const String chat = '/chat';
  static const String knowledge = '/knowledge';
  static const String search = '/search';
  static const String login = '/login';
  static const String settings = '/settings';
  static const String adminUsers = '/admin/users';
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// 供 [GoRouter.refreshListenable] 与 Riverpod 桥接。
class GoRouterRefreshNotifier extends ChangeNotifier {
  void notifyAuthChanged() => notifyListeners();
}

final routerRefreshProvider = Provider<GoRouterRefreshNotifier>((ref) {
  final notifier = GoRouterRefreshNotifier();
  ref.listen<AuthState>(authNotifierProvider, (_, __) {
    notifier.notifyAuthChanged();
  });
  return notifier;
});

/// 全局 [GoRouter]：在 [MaterialApp.router] 中使用 `ref.watch(goRouterProvider)`。
final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    refreshListenable: refresh,
    initialLocation: AppRoutes.landing,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final atLogin = loc == AppRoutes.login;
      final atLanding = loc == AppRoutes.landing;

      final auth = ref.read(authNotifierProvider);

      if (!AppConfig.requireAuth) {
        if (auth is AuthAuthenticated && (atLogin || atLanding)) {
          return AppRoutes.chat;
        }
        return null;
      }

      if (auth is AuthAuthenticated) {
        if (atLogin || atLanding) return AppRoutes.chat;
        return null;
      }

      if (atLogin || atLanding) return null;
      return AppRoutes.login;
    },
    routes: [
      GoRoute(
        path: AppRoutes.landing,
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminUsers,
        builder: (context, state) => const AdminUsersScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                pageBuilder: (context, state) => const NoTransitionPage<void>(
                  child: ChatScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.knowledge,
                pageBuilder: (context, state) => const NoTransitionPage<void>(
                  child: KnowledgeScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                pageBuilder: (context, state) => const NoTransitionPage<void>(
                  child: SearchScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
