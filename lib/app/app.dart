import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/dashboard_config.dart';
import '../core/providers/app_name_provider.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/data/admin_repository.dart';
import 'router/app_router.dart';

/// تطبيق لوحة الإدارة: يتابع صلاحيات المشرف ويبني المسارات بحسبها مع RTL كامل.
class DashboardApp extends ConsumerWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAccessAsync = ref.watch(adminAccessProvider);
    final loadedAppName = ref.watch(appNameProvider).value?.trim();
    final appName = (loadedAppName == null || loadedAppName.isEmpty)
        ? DashboardConfig.defaultAppName
        : loadedAppName;

    // الاحتفاظ بالقيمة السابقة أثناء إعادة الفحص حتى لا يُعاد تركيب الراوتر.
    final currentAdmin = adminAccessAsync.value;

    // عند خطأ مؤقت في فحص الصلاحيات لا نُغلق التطبيق: نعود لشاشة الدخول
    // حيث تظهر رسالة الخطأ وزر إعادة التحقق، أو نحتفظ بآخر حالة معروفة.
    final effectiveAdmin = currentAdmin ?? AdminAccess.unauthenticated();
    if (currentAdmin != null || adminAccessAsync.hasError) {
      return MaterialApp.router(
        title: appName,
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        routerConfig: buildAppRouter(effectiveAdmin),
      );
    }

    return _buildStatusApp(
      appName: appName,
      content: const CircularProgressIndicator(),
    );
  }

  Widget _buildStatusApp({required String appName, required Widget content}) {
    Widget buildPage() => Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(child: Center(child: content)),
    );

    return MaterialApp(
      title: appName,
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      onGenerateRoute: (_) =>
          MaterialPageRoute<void>(builder: (_) => buildPage()),
      // On Web hot restart, platformDispatcher.defaultRouteName may still be a
      // deep link such as /app-config, overriding initialRoute. Ignore it while
      // admin access is loading so no "Could not navigate to initial route"
      // error is reported.
      onGenerateInitialRoutes: (String initialRoute) => [
        MaterialPageRoute<void>(builder: (_) => buildPage()),
      ],
    );
  }
}
