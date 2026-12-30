import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../errors/app_exception.dart';
import '../resources/app_assets.dart';
import '../theme/app_theme.dart';
import 'dashboard_motion.dart';

/// شارة حالة ملوّنة بالعربية بنمط حديث.
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, required this.status, super.key});

  /// 'ok' | 'warn' | 'off' | 'error' | 'info'
  final String label;
  final String status;

  Color get _color => switch (status) {
    'ok' => AppTheme.success,
    'warn' => AppTheme.warning,
    'off' => AppTheme.textSecondary,
    'error' => AppTheme.danger,
    _ => AppTheme.info,
  };

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 5),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// ترويسة موحّدة لصفحات اللوحة بعنوان ووصف وأيقونة وإجراءات اختيارية.
class DashboardPageHeader extends StatelessWidget {
  const DashboardPageHeader({
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.icon,
    this.actions,
    this.delay = Duration.zero,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final IconData? icon;
  final List<Widget>? actions;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return DashboardEntrance(
      delay: delay,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, size: 22, color: Colors.white),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    eyebrow!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.accentGold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppAssets.fontBold,
                    fontSize: 20,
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
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(width: 12),
            Wrap(spacing: 8, runSpacing: 8, children: actions!),
          ],
        ],
      ),
    );
  }
}

/// بطاقة مؤشر تعرض قيمة حقيقية واحدة دون أرقام مُختلقة.
class DashboardStatTile extends StatelessWidget {
  const DashboardStatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.tone = 'primary',
    this.delay = Duration.zero,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final String tone;
  final Duration delay;

  Color get _tone => switch (tone) {
    'success' => AppTheme.success,
    'warning' => AppTheme.warning,
    'danger' => AppTheme.danger,
    'gold' => AppTheme.accentGold,
    'info' => AppTheme.info,
    _ => AppTheme.primary,
  };

  @override
  Widget build(BuildContext context) {
    final color = _tone;
    return DashboardEntrance(
      delay: delay,
      child: DashboardHoverCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppAssets.fontBold,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (caption != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// زر إجراء سريع بتأثير تحويم ناعم.
class DashboardQuickAction extends StatefulWidget {
  const DashboardQuickAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.highlighted = false,
    this.delay = Duration.zero,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool highlighted;
  final Duration delay;

  @override
  State<DashboardQuickAction> createState() => _DashboardQuickActionState();
}

class _DashboardQuickActionState extends State<DashboardQuickAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final active = _hovered && !disabled;

    return DashboardEntrance(
      delay: widget.delay,
      child: MouseRegion(
        onEnter: disabled ? null : (_) => setState(() => _hovered = true),
        onExit: disabled ? null : (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: AnimatedScale(
          scale: active ? 1.02 : 1,
          duration: disabled
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: widget.highlighted
              ? FilledButton.icon(
                  onPressed: widget.onPressed,
                  icon: Icon(widget.icon, size: 18),
                  label: Text(widget.label),
                )
              : OutlinedButton.icon(
                  onPressed: widget.onPressed,
                  icon: Icon(widget.icon, size: 18),
                  label: Text(widget.label),
                ),
        ),
      ),
    );
  }
}

/// بطاقة قسم بعنوان ووصف اختياري وظل ناعم وتأثير تحويم لطيف.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.icon,
    this.accentColor,
    this.delay = Duration.zero,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;
  final Color? accentColor;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? AppTheme.primary;
    return DashboardEntrance(
      delay: delay,
      child: SizedBox(
        width: double.infinity,
        child: DashboardHoverCard(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  right: 0,
                  left: 0,
                  child: Container(
                    height: 3,
                    color: accent.withValues(alpha: 0.75),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (icon != null) ...[
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(icon, size: 19, color: accent),
                            ),
                            const SizedBox(width: 11),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontFamily: AppAssets.fontBold,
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
              ],
            ),
          ),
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
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primarySoft,
                    AppTheme.primarySoft.withValues(alpha: 0.45),
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.12),
                ),
              ),
              child: Icon(
                icon,
                size: 36,
                color: AppTheme.primary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppAssets.fontBold,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.6,
                color: AppTheme.textSecondary,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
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
      builder: (dialogContext) => DashboardEntrance(
        duration: const Duration(milliseconds: 220),
        child: AlertDialog(
          title: Row(
            children: [
              Icon(
                danger ? Icons.warning_amber_rounded : Icons.help_outline,
                color: danger ? AppTheme.danger : AppTheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
      AsyncLoading() => const DashboardLoadingShimmer(),
      AsyncError(:final error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DashboardEntrance(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: AppTheme.danger.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.danger.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppTheme.danger,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppException.friendly(error),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      AsyncData(:final value) =>
        isEmptyData(value)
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
  const InfoBanner({required this.text, this.tone = 'info', super.key});

  /// 'ok' | 'warn' | 'error' | 'info'
  final String text;
  final String tone;

  Color get _color => switch (tone) {
    'ok' => AppTheme.success,
    'warn' => AppTheme.warning,
    'error' => AppTheme.danger,
    _ => AppTheme.info,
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          border: Border.all(color: color.withValues(alpha: 0.22)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Icon(_icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: color, fontSize: 12, height: 1.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
