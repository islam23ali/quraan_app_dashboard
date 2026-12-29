import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/data/admin_repository.dart';
import '../config/dashboard_config.dart';
import '../errors/app_exception.dart';
import '../providers/app_name_provider.dart';
import '../providers/firebase_status_provider.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';

class _NavItemData {
  const _NavItemData({
    required this.path,
    required this.label,
    required this.icon,
  });

  final String path;
  final String label;
  final IconData icon;
}

const List<_NavItemData> _navItems = <_NavItemData>[
  _NavItemData(
    path: '/dashboard',
    label: 'نظرة عامة',
    icon: Icons.dashboard_outlined,
  ),
  _NavItemData(
    path: '/app-config',
    label: 'إعدادات التطبيق',
    icon: Icons.tune,
  ),
  _NavItemData(
    path: '/notifications',
    label: 'الإشعارات',
    icon: Icons.notifications_outlined,
  ),
  _NavItemData(
    path: '/features',
    label: 'إدارة الأقسام',
    icon: Icons.view_list_outlined,
  ),
  _NavItemData(
    path: '/analytics',
    label: 'التحليلات',
    icon: Icons.bar_chart_outlined,
  ),
  _NavItemData(
    path: '/settings',
    label: 'الإعدادات',
    icon: Icons.settings_outlined,
  ),
];

/// الهيكل العام للوحة الإدارة: شريط جانبي ثابت على الشاشات الواسعة وDrawer على الأصغر.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    required this.admin,
    required this.child,
    super.key,
  });

  final AdminAccess admin;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(adminRepositoryProvider).signOut();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppException.friendly(e)),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  void _goTo(BuildContext context, String path) {
    final router = GoRouter.of(context);
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isDrawerOpen) {
      Navigator.of(context).pop();
    }
    router.go(path);
  }

  bool _isItemActive(String currentPath, String itemPath) {
    return currentPath == itemPath || currentPath.startsWith('$itemPath/');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 950;

    final appNameValue = ref.watch(appNameProvider).value?.trim();
    final appName = (appNameValue == null || appNameValue.isEmpty)
        ? DashboardConfig.defaultAppName
        : appNameValue;

    final body = Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          automaticallyImplyLeading: !isWide,
          backgroundColor: AppTheme.surface,
          foregroundColor: AppTheme.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          actions: [
            _buildFirebaseIndicator(),
            if (screenWidth >= 680) ...[
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 230),
                child: Center(
                  child: Text(
                    widget.admin.email ?? '',
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: _isSigningOut
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout, color: AppTheme.textPrimary),
              onPressed: _isSigningOut ? null : _signOut,
            ),
            const SizedBox(width: 8),
          ],
        ),
        drawer: isWide
            ? null
            : Drawer(
                backgroundColor: AppTheme.surface,
                child: SafeArea(
                  child: _buildNavigationColumn(
                    context: context,
                    appName: appName,
                    isDrawer: true,
                  ),
                ),
              ),
        body: isWide
            ? Row(
                children: [
                  SizedBox(
                    width: 250,
                    child: _buildNavigationColumn(
                      context: context,
                      appName: appName,
                      isDrawer: false,
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1, color: AppTheme.border),
                  Expanded(child: widget.child),
                ],
              )
            : widget.child,
      ),
    );

    return body;
  }

  Widget _buildFirebaseIndicator() {
    final statusAsync = ref.watch(firebaseStatusProvider);

    Color color;
    String tooltip;

    if (statusAsync.hasError) {
      color = AppTheme.danger;
      tooltip = 'تعذّر فحص الاتصال بخدمات Firebase — اضغط لإعادة الفحص';
    } else if (statusAsync.hasValue) {
      final statuses = statusAsync.value!.values.toList();
      if (statuses.contains(ServiceStatus.error)) {
        color = AppTheme.danger;
        tooltip = 'بعض خدمات Firebase غير متصلة — اضغط لإعادة الفحص';
      } else if (statuses.contains(ServiceStatus.connected)) {
        color = AppTheme.success;
        tooltip = 'متصل بـ Firebase — اضغط لإعادة الفحص';
      } else {
        color = AppTheme.textSecondary;
        tooltip = 'خدمات Firebase غير متاحة حالياً — اضغط لإعادة الفحص';
      }
    } else {
      color = AppTheme.warning;
      tooltip = 'جارٍ فحص الاتصال بـ Firebase...';
    }

    return Center(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: () => ref.invalidate(firebaseStatusProvider),
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.surface,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationColumn({
    required BuildContext context,
    required String appName,
    required bool isDrawer,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'لوحة المشرف',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppTheme.border),
        Expanded(
          child: ListenableBuilder(
            listenable: GoRouter.of(context).routeInformationProvider,
            builder: (context, _) {
              final currentPath = GoRouter.of(context)
                  .routeInformationProvider
                  .value
                  .uri
                  .path;
              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                itemCount: _navItems.length,
                itemBuilder: (context, index) {
                  final item = _navItems[index];
                  final selected = _isItemActive(currentPath, item.path);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      selected: selected,
                      onTap: () => _goTo(context, item.path),
                      leading: Icon(item.icon, size: 21),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      selectedColor: AppTheme.primary,
                      iconColor: AppTheme.textSecondary,
                      textColor: AppTheme.textPrimary,
                      selectedTileColor: AppTheme.primarySoft,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const Divider(height: 1, color: AppTheme.border),
        if (widget.admin.email != null && widget.admin.email!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.admin.email!,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
          child: ListTile(
            onTap: _isSigningOut ? null : _signOut,
            leading: const Icon(
              Icons.logout,
              size: 20,
              color: AppTheme.danger,
            ),
            title: const Text(
              'تسجيل الخروج',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.danger,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      ],
    );
  }
}
