import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_shell.dart';
import '../../features/app_config/presentation/app_config_screen.dart';
import '../../features/auth/data/admin_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/features_management/presentation/features_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

/// يبني GoRouter بحسب صلاحيات المستخدم الحالية.
///
/// يعاد استخدام نفس نسخة GoRouter ما دام كائن AdminAccess لم يتغيّر لتجنّب
/// إعادة تعيين المسار الحالي عند إعادة بناء DashboardApp (مثل وصول اسم التطبيق).
GoRouter buildAppRouter(AdminAccess admin) {
  final cached = _cachedRouter;
  if (cached != null && identical(_cachedAdmin, admin)) {
    return cached;
  }
  final router = _createAppRouter(admin);
  _cachedAdmin = admin;
  _cachedRouter = router;
  return router;
}

AdminAccess? _cachedAdmin;
GoRouter? _cachedRouter;

CustomTransitionPage<void> _animatedPage(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 210),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final isRtl = Directionality.maybeOf(context) == TextDirection.rtl;
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
          child: SlideTransition(
            // في RTL تدخل الصفحة الجديدة من اليمين باتجاه اليسار.
            position: Tween<Offset>(
              begin: isRtl ? const Offset(0.025, 0) : const Offset(-0.025, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

GoRouter _createAppRouter(AdminAccess admin) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final location = state.uri.path;

      if (!admin.isAuthenticated && location != '/login') {
        return '/login';
      }
      if (admin.isAuthenticated && !admin.isAdmin && location != '/login') {
        return '/login';
      }
      if (admin.canWrite && location == '/login') {
        return '/dashboard';
      }
      if (location == '/') {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => admin.canWrite ? '/dashboard' : '/login',
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        pageBuilder: (context, state) =>
            _animatedPage(context, state, const LoginScreen()),
      ),
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        pageBuilder: (context, state) => _animatedPage(
          context,
          state,
          AppShell(admin: admin, child: const DashboardScreen()),
        ),
      ),
      GoRoute(
        path: '/app-config',
        name: 'app-config',
        pageBuilder: (context, state) => _animatedPage(
          context,
          state,
          AppShell(admin: admin, child: const AppConfigScreen()),
        ),
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        pageBuilder: (context, state) => _animatedPage(
          context,
          state,
          AppShell(admin: admin, child: const NotificationsScreen()),
        ),
      ),
      GoRoute(
        path: '/features',
        name: 'features',
        pageBuilder: (context, state) => _animatedPage(
          context,
          state,
          AppShell(admin: admin, child: const FeaturesScreen()),
        ),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        pageBuilder: (context, state) => _animatedPage(
          context,
          state,
          AppShell(admin: admin, child: const SettingsScreen()),
        ),
      ),
    ],
  );
}
