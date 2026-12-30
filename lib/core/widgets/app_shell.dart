import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/data/admin_repository.dart';
import '../config/dashboard_config.dart';
import '../errors/app_exception.dart';
import '../providers/app_name_provider.dart';
import '../providers/firebase_status_provider.dart';
import '../resources/app_assets.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import 'brand_assets.dart';
import 'dashboard_motion.dart';
import 'dashboard_toast.dart';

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
  _NavItemData(path: '/app-config', label: 'إعدادات التطبيق', icon: Icons.tune),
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
    path: '/settings',
    label: 'الإعدادات',
    icon: Icons.settings_outlined,
  ),
];

/// الهيكل العام للوحة الإدارة: شريط جانبي زمردي أنيق على الشاشات الواسعة
/// وDrawer على الأصغر، مع ترويسة علوية نظيفة وانتقال سلس بين الصفحات.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.admin, required this.child, super.key});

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
        DashboardToast.error(context, AppException.friendly(e));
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

    final currentPath = ListenableBuilder(
      listenable: GoRouter.of(context).routeInformationProvider,
      builder: (context, _) {
        final path = GoRouter.of(context)
            .routeInformationProvider
            .value
            .uri
            .path;
        final activeItem = _navItems
            .where((item) => _isItemActive(path, item.path))
            .firstOrNull;
        final pageTitle = activeItem?.label ?? 'لوحة الإدارة';

        final content = DecoratedBox(
          decoration: const BoxDecoration(gradient: AppTheme.canvasGradient),
          child: DashboardContentSwitcher(routePath: path, child: widget.child),
        );

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: AppTheme.background,
            appBar: AppBar(
              automaticallyImplyLeading: !isWide,
              backgroundColor: AppTheme.surface.withValues(alpha: 0.94),
              foregroundColor: AppTheme.textPrimary,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              titleSpacing: isWide ? 24 : 8,
              title: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pageTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppAssets.fontBold,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'لوحة الإدارة / $appName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                _buildFirebaseStatusChip(),
                if (screenWidth >= 680) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryMist,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: AppTheme.primary,
                            child: Text(
                              (widget.admin.email?.isNotEmpty ?? false)
                                  ? widget.admin.email!
                                        .substring(0, 1)
                                        .toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              widget.admin.email ?? '',
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Tooltip(
                  message: 'تسجيل الخروج',
                  child: IconButton(
                    onPressed: _isSigningOut ? null : _signOut,
                    icon: _isSigningOut
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.logout_rounded,
                            color: AppTheme.textSecondary,
                            size: 20,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
            drawer: isWide
                ? null
                : Drawer(
                    backgroundColor: AppTheme.primaryDeep,
                    child: SafeArea(
                      child: _buildNavigationColumn(
                        context: context,
                        appName: appName,
                      ),
                    ),
                  ),
            body: isWide
                ? Row(
                    children: [
                      SizedBox(
                        width: 256,
                        child: _buildNavigationColumn(
                          context: context,
                          appName: appName,
                        ),
                      ),
                      Expanded(child: content),
                    ],
                  )
                : content,
          ),
        );
      },
    );

    return currentPath;
  }

  Widget _buildFirebaseStatusChip() {
    final statusAsync = ref.watch(firebaseStatusProvider);

    Color color;
    String label;
    String tooltip;

    if (statusAsync.hasError) {
      color = AppTheme.danger;
      label = 'خطأ الاتصال';
      tooltip = 'تعذّر فحص الاتصال بخدمات Firebase — اضغط لإعادة الفحص';
    } else if (statusAsync.hasValue) {
      final statuses = statusAsync.value!.values.toList();
      if (statuses.contains(ServiceStatus.error)) {
        color = AppTheme.danger;
        label = 'خطأ جزئي';
        tooltip = 'بعض خدمات Firebase غير متصلة — اضغط لإعادة الفحص';
      } else if (statuses.contains(ServiceStatus.connected)) {
        color = AppTheme.success;
        label = 'متصل';
        tooltip = 'متصل بـ Firebase — اضغط لإعادة الفحص';
      } else {
        color = AppTheme.warning;
        label = 'غير مفعّل';
        tooltip = 'خدمات Firebase غير متاحة حالياً — اضغط لإعادة الفحص';
      }
    } else {
      color = AppTheme.warning;
      label = 'جارٍ الفحص';
      tooltip = 'جارٍ فحص الاتصال بـ Firebase...';
    }

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => ref.invalidate(firebaseStatusProvider),
        borderRadius: BorderRadius.circular(20),
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.24)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PulsingStatusDot(
                color: color,
                tooltip: tooltip,
                size: 8,
                onTap: () => ref.invalidate(firebaseStatusProvider),
              ),
              const SizedBox(width: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationColumn({
    required BuildContext context,
    required String appName,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.primaryGradient),
      child: Stack(
        children: [
          // زخرفة هندسية هادئة تضيف عمقاً دون تشتيت.
          Positioned(
            top: -70,
            left: -70,
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 90,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.accentGold.withValues(alpha: 0.09),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DashboardEntrance(
                  delay: const Duration(milliseconds: 40),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const AppLogo(size: 42, radius: 11),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppAssets.fontBold,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'لوحة المشرف',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.accentGold.withValues(
                                    alpha: 0.95,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  child: BismillahBanner(
                    height: 28,
                    color: AppTheme.accentGold.withValues(alpha: 0.9),
                  ),
                ),
                Divider(
                  height: 22,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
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
                          horizontal: 12,
                          vertical: 6,
                        ),
                        itemCount: _navItems.length,
                        itemBuilder: (context, index) {
                          final item = _navItems[index];
                          final selected = _isItemActive(
                            currentPath,
                            item.path,
                          );
                          return _NavTile(
                            item: item,
                            selected: selected,
                            delay: Duration(milliseconds: 60 + index * 40),
                            onTap: () => _goTo(context, item.path),
                          );
                        },
                      );
                    },
                  ),
                ),
                Divider(
                  height: 18,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
                  child: DashboardEntrance(
                    delay: const Duration(milliseconds: 260),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.admin.email != null &&
                              widget.admin.email!.isNotEmpty)
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: AppTheme.accentGold
                                      .withValues(alpha: 0.9),
                                  child: Text(
                                    widget.admin.email!
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'حساب المشرف',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      Text(
                                        widget.admin.email!,
                                        textDirection: TextDirection.ltr,
                                        textAlign: TextAlign.right,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 8),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isSigningOut ? null : _signOut,
                              borderRadius: BorderRadius.circular(9),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    _isSigningOut
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.logout_rounded,
                                            size: 17,
                                            color: Colors.white,
                                          ),
                                    const SizedBox(width: 9),
                                    const Text(
                                      'تسجيل الخروج',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// عنصر تنقّل بمؤشر اختيار متحرك وتأثير تمرير ناعم.
class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.delay,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final Duration delay;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final duration = disabled
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final active = widget.selected;
    final background = active
        ? Colors.white.withValues(alpha: 0.16)
        : (_hovered
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.transparent);

    return DashboardEntrance(
      delay: widget.delay,
      duration: const Duration(milliseconds: 320),
      offset: const Offset(-0.025, 0),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: MouseRegion(
          onEnter: disabled ? null : (_) => setState(() => _hovered = true),
          onExit: disabled ? null : (_) => setState(() => _hovered = false),
          cursor: SystemMouseCursors.click,
          child: Semantics(
            button: true,
            selected: widget.selected,
            label: widget.item.label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: active
                          ? Colors.white.withValues(alpha: 0.20)
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        width: active ? 3.5 : 0,
                        height: active ? 22 : 0,
                        decoration: BoxDecoration(
                          color: AppTheme.accentGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      AnimatedSize(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: SizedBox(width: active ? 10 : 0),
                      ),
                      AnimatedScale(
                        scale: active || _hovered ? 1.08 : 1,
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          widget.item.icon,
                          size: 20,
                          color: active
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontFamily: AppAssets.fontRegular,
                            fontSize: 13,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.78),
                          ),
                          child: Text(widget.item.label),
                        ),
                      ),
                      if (active)
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 16,
                          color: AppTheme.accentGold.withValues(alpha: 0.95),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
