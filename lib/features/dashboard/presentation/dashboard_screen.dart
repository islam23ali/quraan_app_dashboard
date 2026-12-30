import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/providers/firebase_status_provider.dart';
import '../../../core/resources/app_assets.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_assets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dashboard_motion.dart';
import '../../app_config/data/app_config_repository.dart';
import '../../app_config/domain/app_config_model.dart';
import '../../features_management/data/features_repository.dart';
import '../../features_management/domain/feature_item_model.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/domain/notification_models.dart';

/// شاشة النظرة العامة: تعرض بيانات حقيقية فقط من مزوّدات Firebase دون أرقام وهمية.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configAsync = ref.watch(appConfigStreamProvider);
    final notificationsAsync = ref.watch(notificationsHistoryProvider);
    final featuresAsync = ref.watch(featuresStreamProvider);
    final firebaseStatusAsync = ref.watch(firebaseStatusProvider);

    final router = GoRouter.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeroBanner(configAsync, firebaseStatusAsync),
              const SizedBox(height: 16),
              DashboardEntrance(
                delay: const Duration(milliseconds: 60),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    DashboardQuickAction(
                      label: 'إعدادات التطبيق',
                      icon: Icons.tune,
                      highlighted: true,
                      delay: const Duration(milliseconds: 70),
                      onPressed: () => router.go('/app-config'),
                    ),
                    DashboardQuickAction(
                      label: 'إدارة الأقسام',
                      icon: Icons.view_list_outlined,
                      delay: const Duration(milliseconds: 100),
                      onPressed: () => router.go('/features'),
                    ),
                    DashboardQuickAction(
                      label: 'فتح الإشعارات',
                      icon: Icons.notifications_outlined,
                      delay: const Duration(milliseconds: 130),
                      onPressed: () => router.go('/notifications'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _buildStatStrip(
                configAsync: configAsync,
                notificationsAsync: notificationsAsync,
                featuresAsync: featuresAsync,
                firebaseStatusAsync: firebaseStatusAsync,
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth;
                  final twoColumns = maxWidth >= 980;
                  final cardWidth = twoColumns ? (maxWidth - 16) / 2 : maxWidth;

                  final cards = <Widget>[
                    SizedBox(
                      width: cardWidth,
                      child: _buildConfigCard(ref, context, configAsync),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildFirebaseStatusCard(ref, firebaseStatusAsync),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildNotificationsCard(
                        context,
                        notificationsAsync,
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildFeaturesCard(context, featuresAsync),
                    ),
                  ];

                  return Wrap(spacing: 16, runSpacing: 16, children: cards);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ترويسة زمردية بصورة التطبيق والبسملة من أصول الموبايل مع حالة حيّة.
  Widget _buildHeroBanner(
    AsyncValue<AppConfigModel?> configAsync,
    AsyncValue<Map<String, ServiceStatus>> firebaseStatusAsync,
  ) {
    final config = configAsync.value;
    final statusMap = firebaseStatusAsync.value;
    final connectedCount =
        statusMap?.values
            .where((status) => status == ServiceStatus.connected)
            .length ??
        0;

    String statusLabel;
    Color statusColor;
    if (config?.appMode.isMaintenance ?? false) {
      statusLabel = 'وضع الصيانة مفعّل';
      statusColor = AppTheme.accentGold;
    } else if (config?.appMode.forceUpdate ?? false) {
      statusLabel = 'التحديث الإجباري مفعّل';
      statusColor = AppTheme.accentGold;
    } else if (config != null) {
      statusLabel = 'التطبيق يعمل بصورة طبيعية';
      statusColor = const Color(0xFF7BE0B6);
    } else {
      statusLabel = 'جارٍ تحميل إعدادات التطبيق';
      statusColor = Colors.white70;
    }

    return DashboardEntrance(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 158),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            boxShadow: AppTheme.elevatedShadow,
          ),
          child: Stack(
            children: [
              Positioned(
                top: -80,
                left: -50,
                child: IgnorePointer(
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -120,
                right: 60,
                child: IgnorePointer(
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.accentGold.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const AppLogo(size: 56, radius: 13),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const BismillahBanner(
                            height: 32,
                            color: AppTheme.accentGold,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'نظرة عامة',
                            style: TextStyle(
                              fontFamily: AppAssets.fontBold,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ملخص حيّ لإعدادات التطبيق وسجل الإشعارات وحالة خدمات Firebase',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _HeroStatusPill(
                                label: statusLabel,
                                color: statusColor,
                              ),
                              _HeroStatusPill(
                                label: 'خدمات متصلة: $connectedCount',
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatStrip({
    required AsyncValue<AppConfigModel?> configAsync,
    required AsyncValue<List<NotificationDraft>> notificationsAsync,
    required AsyncValue<List<FeatureItem>> featuresAsync,
    required AsyncValue<Map<String, ServiceStatus>> firebaseStatusAsync,
  }) {
    final config = configAsync.value;
    final sentNotifications = (notificationsAsync.value ?? const [])
        .where((n) => n.status == NotificationStatus.sent)
        .length;
    final featuresCount = featuresAsync.value?.length;
    final statusMap = firebaseStatusAsync.value;
    final connected =
        statusMap?.values.where((s) => s == ServiceStatus.connected).length ??
        0;

    final configValue = switch (configAsync) {
      AsyncLoading() => 'جارٍ الفحص',
      AsyncData(:final value) => value == null ? 'غير موجود' : 'موجود',
      AsyncError() => 'تعذّر القراءة',
    };

    var modeValue = 'طبيعي';
    var modeTone = 'success';
    if (config?.appMode.isMaintenance ?? false) {
      modeValue = 'صيانة';
      modeTone = 'warning';
    } else if (config?.appMode.forceUpdate ?? false) {
      modeValue = 'تحديث إجباري';
      modeTone = 'warning';
    }

    final tiles = <Widget>[
      DashboardStatTile(
        label: 'مستند الإعدادات',
        value: configValue,
        caption:
            '${DashboardConfig.appConfigCollection}/${DashboardConfig.appConfigDocument}',
        icon: Icons.tune_rounded,
        tone: config == null ? 'warning' : 'success',
        delay: const Duration(milliseconds: 100),
      ),
      DashboardStatTile(
        label: 'وضع التطبيق',
        value: modeValue,
        caption: 'الصيانة والتحديث الإجباري',
        icon: Icons.wifi_tethering_outlined,
        tone: modeTone,
        delay: const Duration(milliseconds: 145),
      ),
      DashboardStatTile(
        label: 'الإشعارات المرسلة',
        value: '$sentNotifications',
        caption: 'من سجل الإرسال في Firebase',
        icon: Icons.send_rounded,
        tone: 'gold',
        delay: const Duration(milliseconds: 190),
      ),
      DashboardStatTile(
        label: 'الأقسام المسجّلة',
        value: featuresCount == null ? '—' : '$featuresCount',
        caption: statusMap == null
            ? 'خدمات Firebase: جارٍ الفحص'
            : 'خدمات Firebase متصلة: $connected',
        icon: Icons.widgets_outlined,
        tone: 'info',
        delay: const Duration(milliseconds: 235),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1040
            ? 4
            : (constraints.maxWidth >= 580 ? 2 : 1);
        final gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }

  Widget _buildMissingConfigContent(BuildContext context) {
    return EmptyState(
      icon: Icons.inbox_outlined,
      title: 'لا توجد إعدادات محفوظة للتطبيق',
      message:
          'لم يتم العثور على مستند الإعدادات (${DashboardConfig.appConfigCollection}/${DashboardConfig.appConfigDocument}). '
          'أنشئ الإعدادات واضبطها من شاشة إعدادات التطبيق.',
      action: FilledButton.icon(
        onPressed: () => GoRouter.of(context).go('/app-config'),
        icon: const Icon(Icons.tune, size: 18),
        label: const Text('الانتقال إلى إعدادات التطبيق'),
      ),
    );
  }

  Widget _buildConfigCard(
    WidgetRef ref,
    BuildContext context,
    AsyncValue<AppConfigModel?> configAsync,
  ) {
    final missingContent = _buildMissingConfigContent(context);

    return SectionCard(
      title: 'حالة إعدادات التطبيق',
      subtitle: 'وجود المستند ووضع الصيانة والتحديث الإجباري وآخر تعديل',
      icon: Icons.tune_rounded,
      delay: const Duration(milliseconds: 260),
      trailing: IconButton(
        tooltip: 'تحديث الإعدادات',
        icon: const Icon(Icons.refresh, size: 20),
        onPressed: () => ref.invalidate(appConfigStreamProvider),
      ),
      child: AsyncStateView<AppConfigModel?>(
        asyncValue: configAsync,
        emptyBuilder: missingContent,
        builder: (config) {
          if (config == null) return missingContent;

          final mode = config.appMode;
          final metadata = config.metadata;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StatusBadge(label: 'المستند موجود', status: 'ok'),
              const SizedBox(height: 14),
              _StatusLine(
                label: 'وضع الصيانة',
                badgeLabel: mode.isMaintenance ? 'مفعّل' : 'غير مفعّل',
                badgeStatus: mode.isMaintenance ? 'warn' : 'ok',
              ),
              const SizedBox(height: 10),
              _StatusLine(
                label: 'التحديث الإجباري (Force Update)',
                badgeLabel: mode.forceUpdate ? 'مفعّل' : 'غير مفعّل',
                badgeStatus: mode.forceUpdate ? 'warn' : 'ok',
              ),
              if (mode.isMaintenance) ...[
                const SizedBox(height: 14),
                const InfoBanner(
                  text: 'وضع الصيانة مفعّل حالياً على التطبيق.',
                  tone: 'warn',
                ),
              ],
              if (mode.forceUpdate) ...[
                const SizedBox(height: 4),
                const InfoBanner(
                  text: 'التحديث الإجباري (Force Update) مفعّل حالياً على التطبيق.',
                  tone: 'warn',
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 16, color: AppTheme.border),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      metadata?.updatedAt != null
                          ? 'آخر تعديل: ${_formatDateTime(metadata!.updatedAt!)}'
                          : 'آخر تعديل: غير متوفر',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Text(
                    'بواسطة:',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (metadata?.updatedByEmail.trim().isNotEmpty ?? false)
                          ? metadata!.updatedByEmail
                          : 'غير متوفر',
                      textDirection:
                          (metadata?.updatedByEmail.trim().isNotEmpty ?? false)
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFirebaseStatusCard(
    WidgetRef ref,
    AsyncValue<Map<String, ServiceStatus>> firebaseStatusAsync,
  ) {
    return SectionCard(
      title: 'حالة اتصال Firebase',
      subtitle: 'نتيجة الفحص المباشر لخدمات المشروع',
      icon: Icons.cloud_done_outlined,
      accentColor: AppTheme.info,
      delay: const Duration(milliseconds: 300),
      trailing: IconButton(
        tooltip: 'إعادة فحص الخدمات',
        icon: const Icon(Icons.refresh, size: 20),
        onPressed: () => ref.invalidate(firebaseStatusProvider),
      ),
      child: AsyncStateView<Map<String, ServiceStatus>>(
        asyncValue: firebaseStatusAsync,
        emptyBuilder: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'لا توجد نتائج فحص متاحة',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ),
        builder: (statusMap) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in statusMap.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _StatusLine(
                    label: _serviceArabicLabel(entry.key),
                    badgeLabel: _serviceStatusLabel(entry.value),
                    badgeStatus: _serviceBadgeStatus(entry.value),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNotificationsCard(
    BuildContext context,
    AsyncValue<List<NotificationDraft>> notificationsAsync,
  ) {
    return SectionCard(
      title: 'آخر الإشعارات المرسلة',
      subtitle: 'أحدث الإشعارات التي تم إرسالها بنجاح',
      icon: Icons.notifications_none_rounded,
      accentColor: AppTheme.accentGold,
      delay: const Duration(milliseconds: 340),
      trailing: TextButton(
        onPressed: () => GoRouter.of(context).go('/notifications'),
        child: const Text('فتح الإشعارات'),
      ),
      child: AsyncStateView<List<NotificationDraft>>(
        asyncValue: notificationsAsync,
        emptyBuilder: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'لا توجد إشعارات مرسلة بعد',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        builder: (notifications) {
          final sent = notifications
              .where((n) => n.status == NotificationStatus.sent)
              .take(5)
              .toList();
          if (sent.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'لا توجد إشعارات مرسلة بعد',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in sent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title.isEmpty
                                  ? 'إشعار بدون عنوان'
                                  : item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (item.createdAt != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                _formatDateTime(item.createdAt!),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: item.status.label,
                        status: _notificationBadgeStatus(item.status),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFeaturesCard(
    BuildContext context,
    AsyncValue<List<FeatureItem>> featuresAsync,
  ) {
    return SectionCard(
      title: 'إدارة الأقسام',
      subtitle: 'عدد الأقسام المسجلة في التطبيق',
      icon: Icons.view_list_outlined,
      accentColor: AppTheme.success,
      delay: const Duration(milliseconds: 380),
      trailing: TextButton(
        onPressed: () => GoRouter.of(context).go('/features'),
        child: const Text('فتح الأقسام'),
      ),
      child: AsyncStateView<List<FeatureItem>>(
        asyncValue: featuresAsync,
        emptyBuilder: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'لا توجد أقسام مسجلة حالياً',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        builder: (features) {
          return _StatusLine(
            label: 'عدد Features المسجلة',
            badgeLabel: '${features.length}',
            badgeStatus: features.isEmpty ? 'off' : 'info',
          );
        },
      ),
    );
  }

  static String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${local.year}/${twoDigits(local.month)}/${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }

  static String _notificationBadgeStatus(NotificationStatus status) {
    return switch (status) {
      NotificationStatus.sent => 'ok',
      NotificationStatus.failed => 'error',
      NotificationStatus.scheduled => 'info',
      NotificationStatus.draft => 'off',
    };
  }

  static String _serviceArabicLabel(String key) {
    return switch (key) {
      'Firebase Core' => 'نواة Firebase',
      'Authentication' => 'المصادقة (Authentication)',
      'Cloud Firestore' => 'قاعدة بيانات Firestore',
      'Realtime Database' => 'قاعدة البيانات الفورية (RTDB)',
      'Notification Backend' => 'خادم الإشعارات',
      _ => key,
    };
  }

  static String _serviceStatusLabel(ServiceStatus status) => switch (status) {
    ServiceStatus.connected => 'متصل',
    ServiceStatus.configured => 'مُفعّل في البناء',
    ServiceStatus.error => 'خطأ في الاتصال',
    ServiceStatus.unavailable => 'غير متاح / غير مفعّل',
  };

  static String _serviceBadgeStatus(ServiceStatus status) {
    return switch (status) {
      ServiceStatus.connected => 'ok',
      ServiceStatus.configured => 'warn',
      ServiceStatus.error => 'error',
      ServiceStatus.unavailable => 'off',
    };
  }
}

class _HeroStatusPill extends StatelessWidget {
  const _HeroStatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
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
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.label,
    required this.badgeLabel,
    required this.badgeStatus,
  });

  final String label;
  final String badgeLabel;
  final String badgeStatus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
          ),
        ),
        const SizedBox(width: 8),
        StatusBadge(label: badgeLabel, status: badgeStatus),
      ],
    );
  }
}
