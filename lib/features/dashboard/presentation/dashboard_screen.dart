import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/providers/firebase_status_provider.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نظرة عامة',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ملخص حيّ لإعدادات التطبيق وسجل الإشعارات وحالة خدمات Firebase',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => router.go('/app-config'),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('إعدادات التطبيق'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => router.go('/features'),
                    icon: const Icon(Icons.view_list_outlined, size: 18),
                    label: const Text('إدارة الأقسام'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              final twoColumns = maxWidth >= 980;
              final cardWidth = twoColumns
                  ? (maxWidth - 16) / 2
                  : maxWidth;

              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _buildConfigCard(ref, context, configAsync),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _buildFirebaseStatusCard(
                      ref,
                      firebaseStatusAsync,
                    ),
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
                    child: _buildFeaturesCard(
                      context,
                      featuresAsync,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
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
      title: 'إعدادات التطبيق ووضع التشغيل',
      subtitle: 'وضع الصيانة والتحديث الإجباري وآخر تعديل',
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
              Row(
                children: [
                  const StatusBadge(label: 'المستند موجود', status: 'ok'),
                ],
              ),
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
              const SizedBox(height: 10),
              _StatusLine(
                label: 'وضع التطوير (Dev Mode)',
                badgeLabel: mode.isDev ? 'مفعّل' : 'غير مفعّل',
                badgeStatus: mode.isDev ? 'info' : 'off',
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
              if (metadata != null) ...[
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
                        metadata.updatedAt != null
                            ? 'آخر تعديل: ${_formatDateTime(metadata.updatedAt!)}'
                            : 'آخر تعديل: غير متوفر',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (metadata.updatedByEmail.trim().isNotEmpty) ...[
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
                          metadata.updatedByEmail,
                          textDirection: TextDirection.ltr,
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
              ],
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
      title: 'الإشعارات',
      subtitle: 'سجل الإشعارات المحفوظة في Firestore',
      trailing: TextButton(
        onPressed: () => GoRouter.of(context).go('/notifications'),
        child: const Text('فتح الإشعارات'),
      ),
      child: AsyncStateView<List<NotificationDraft>>(
        asyncValue: notificationsAsync,
        emptyBuilder: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'لا توجد سجلات',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        builder: (notifications) {
          if (notifications.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'لا توجد سجلات',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            );
          }
          final recent = notifications.take(5).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'عدد السجلات: ${notifications.length}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final item in recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title.isEmpty ? 'إشعار بدون عنوان' : item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textPrimary,
                          ),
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
      subtitle: 'الأقسام والمزايا المسجلة في التطبيق',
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
          if (features.isEmpty) {
            return const Text(
              'لا توجد أقسام مسجلة حالياً',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            );
          }
          final visibleCount = features.where((f) => f.isVisible).length;
          final enabledCount = features.where((f) => f.isEnabled).length;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusLine(
                label: 'إجمالي الأقسام',
                badgeLabel: '${features.length}',
                badgeStatus: 'info',
              ),
              const SizedBox(height: 10),
              _StatusLine(
                label: 'الأقسام الظاهرة للمستخدم',
                badgeLabel: '$visibleCount',
                badgeStatus: 'ok',
              ),
              const SizedBox(height: 10),
              _StatusLine(
                label: 'الأقسام المفعّلة',
                badgeLabel: '$enabledCount',
                badgeStatus: 'ok',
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
      title: 'حالة خدمات Firebase',
      subtitle: 'نتيجة الفحص المباشر لخدمات المشروع',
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
      'Analytics' => 'التحليلات (Analytics)',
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
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        StatusBadge(label: badgeLabel, status: badgeStatus),
      ],
    );
  }
}
