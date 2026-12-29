import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../errors/app_exception.dart';
import '../theme/app_theme.dart';

/// شارة حالة ملوّنة بالعربية.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.status,
    super.key,
  });

  /// 'ok' | 'warn' | 'off' | 'error' | 'info'
  final String label;
  final String status;

  Color get _color => switch (status) {
        'ok' => AppTheme.success,
        'warn' => AppTheme.warning,
        'off' => AppTheme.textSecondary,
        'error' => AppTheme.danger,
        _ => const Color(0xFF3182CE),
      };

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// بطاقة قسم بعنوان ووصف اختياري.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

/// حالة فارغة واضحة بدل بيانات وهمية.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppTheme.textSecondary.withValues(alpha: 0.55)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// مربع تأكيد قبل العمليات الخطيرة.
class ConfirmDialog {
  static Future<bool> confirm({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    bool danger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(backgroundColor: AppTheme.danger)
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }
}

/// يعرض Loading / Error / Empty / Data بشكل موحّد.
class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    required this.asyncValue,
    required this.builder,
    this.emptyBuilder,
    super.key,
  });

  final AsyncValue<T> asyncValue;
  final Widget Function(T data) builder;
  final Widget? emptyBuilder;

  static bool isEmptyData(Object? data) =>
      data == null ||
      (data is Iterable && data.isEmpty) ||
      (data is Map && data.isEmpty);

  @override
  Widget build(BuildContext context) {
    return switch (asyncValue) {
      AsyncLoading() => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
      AsyncError(:final error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: AppTheme.danger, size: 40),
                const SizedBox(height: 10),
                Text(
                  AppException.friendly(error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppTheme.danger),
                ),
              ],
            ),
          ),
        ),
      AsyncData(:final value) => isEmptyData(value)
          ? (emptyBuilder ??
              const EmptyState(
                icon: Icons.inbox_outlined,
                title: 'لا توجد بيانات بعد',
                message: 'ستظهر البيانات هنا بمجرد توفرها في Firebase.',
              ))
          : builder(value),
    };
  }
}

/// شريط تنبيه/معلومة غير سرية.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    required this.text,
    this.tone = 'info',
    super.key,
  });

  /// 'ok' | 'warn' | 'error' | 'info'
  final String text;
  final String tone;

  Color get _color => switch (tone) {
        'ok' => AppTheme.success,
        'warn' => AppTheme.warning,
        'error' => AppTheme.danger,
        _ => const Color(0xFF3182CE),
      };

  IconData get _icon => switch (tone) {
        'ok' => Icons.check_circle_outline,
        'warn' => Icons.warning_amber_outlined,
        'error' => Icons.error_outline,
        _ => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
