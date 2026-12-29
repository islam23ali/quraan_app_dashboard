import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/dashboard_config.dart';
import '../core/errors/app_exception.dart';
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

    if (currentAdmin != null && !adminAccessAsync.hasError) {
      return MaterialApp.router(
        title: appName,
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
        routerConfig: buildAppRouter(currentAdmin),
      );
    }

    return switch (adminAccessAsync) {
      AsyncError(:final error) => _buildStatusApp(
          appName: appName,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppTheme.danger,
              ),
              const SizedBox(height: 16),
              const Text(
                'تعذّر التحقق من صلاحيات الحساب',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  AppException.friendly(error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => ref.invalidate(adminAccessProvider),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      _ => _buildStatusApp(
          appName: appName,
          content: const CircularProgressIndicator(),
        ),
    };
  }

  Widget _buildStatusApp({
    required String appName,
    required Widget content,
  }) {
    return MaterialApp(
      title: appName,
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: Center(child: content),
        ),
      ),
    );
  }
}
