import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// أنماط التنبيه العائم في أعلى يمين اللوحة.
enum DashboardToastTone { success, error, info, warning }

class _ToastRequest {
  const _ToastRequest({
    required this.id,
    required this.message,
    required this.tone,
    required this.title,
    required this.icon,
    required this.duration,
  });

  final int id;
  final String message;
  final DashboardToastTone tone;
  final String? title;
  final IconData? icon;
  final Duration duration;
}

/// تنبيه عائم متحرك يظهر في أعلى يمين الشاشة دائماً (RTL)، ويحل محل أي تنبيه سابق.
///
/// يُعرض عبر Overlay خفيف لا يغطي الشاشة ولا يعترض التفاعل مع بقية التطبيق؛
/// التنبيه نفسه فقط يستقبل النقر لإغلاقه، ويُغلق تلقائياً بعد [defaultDuration].
class DashboardToast {
  DashboardToast._();

  static const Duration defaultDuration = Duration(milliseconds: 3200);
  static const Duration animationDuration = Duration(milliseconds: 240);

  static final ValueNotifier<_ToastRequest?> _request =
      ValueNotifier<_ToastRequest?>(null);
  static OverlayEntry? _entry;
  static int _nextId = 0;

  /// يعرض رسالة في أعلى يمين الشاشة، ويستبدل أي تنبيه ظاهر حالياً.
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    DashboardToastTone tone = DashboardToastTone.info,
    Duration duration = defaultDuration,
    String? title,
    IconData? icon,
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _request.value = _ToastRequest(
      id: ++_nextId,
      message: message,
      tone: isError ? DashboardToastTone.error : tone,
      title: title,
      icon: icon,
      duration: duration,
    );
    _ensureEntry(overlay);
  }

  static void success(
    BuildContext context,
    String message, {
    Duration duration = defaultDuration,
    String? title,
  }) => show(
    context,
    message,
    tone: DashboardToastTone.success,
    duration: duration,
    title: title,
  );

  static void error(
    BuildContext context,
    String message, {
    Duration duration = defaultDuration,
    String? title,
  }) => show(
    context,
    message,
    tone: DashboardToastTone.error,
    duration: duration,
    title: title,
  );

  static void info(
    BuildContext context,
    String message, {
    Duration duration = defaultDuration,
    String? title,
  }) => show(
    context,
    message,
    tone: DashboardToastTone.info,
    duration: duration,
    title: title,
  );

  static void warning(
    BuildContext context,
    String message, {
    Duration duration = defaultDuration,
    String? title,
  }) => show(
    context,
    message,
    tone: DashboardToastTone.warning,
    duration: duration,
    title: title,
  );

  /// يغلق التنبيه الحالي مع حركة خروج.
  static void dismiss() {
    if (_request.value != null) _request.value = null;
  }

  static void _ensureEntry(OverlayState overlay) {
    final existing = _entry;
    if (existing != null && existing.mounted) return;
    final entry = OverlayEntry(
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: _DashboardToastHost(request: _request),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }
}

class _DashboardToastHost extends StatefulWidget {
  const _DashboardToastHost({required this.request});

  final ValueNotifier<_ToastRequest?> request;

  @override
  State<_DashboardToastHost> createState() => _DashboardToastHostState();
}

class _DashboardToastHostState extends State<_DashboardToastHost> {
  _ToastRequest? _current;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _current = widget.request.value;
    if (_current != null) {
      _timer = Timer(_current!.duration, _expire);
    }
    widget.request.addListener(_handleRequest);
  }

  @override
  void dispose() {
    widget.request.removeListener(_handleRequest);
    _timer?.cancel();
    super.dispose();
  }

  void _handleRequest() {
    final next = widget.request.value;
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _current = next);
    if (next != null) {
      _timer = Timer(next.duration, _expire);
    }
  }

  void _expire() {
    if (!mounted) return;
    final latest = widget.request.value;
    if (latest != null && latest.id == _current?.id) {
      widget.request.value = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final disabled = MediaQuery.disableAnimationsOf(context);

    // Align يختبر فقط الطفل، لذلك لا يعترض أي منطقة خارج بطاقة التنبيه.
    return Align(
      alignment: Alignment.topRight,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AnimatedSwitcher(
            duration: disabled
                ? Duration.zero
                : DashboardToast.animationDuration,
            reverseDuration: disabled
                ? Duration.zero
                : const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              if (disabled) return child;
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.06, -0.18),
                  end: Offset.zero,
                ).animate(curved),
                child: FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.95, end: 1).animate(curved),
                    child: child,
                  ),
                ),
              );
            },
            child: current == null
                ? const SizedBox.shrink(key: ValueKey<String>('empty'))
                : _ToastCard(
                    key: const ValueKey<String>('toast'),
                    request: current,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({required this.request, super.key});

  final _ToastRequest request;

  Color get _accent => switch (request.tone) {
    DashboardToastTone.success => AppTheme.success,
    DashboardToastTone.error => AppTheme.danger,
    DashboardToastTone.warning => AppTheme.warning,
    DashboardToastTone.info => const Color(0xFF3182CE),
  };

  IconData get _icon =>
      request.icon ??
      switch (request.tone) {
        DashboardToastTone.success => Icons.check_circle_outline,
        DashboardToastTone.error => Icons.error_outline,
        DashboardToastTone.warning => Icons.warning_amber_outlined,
        DashboardToastTone.info => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    final accent = _accent;
    final disabled = MediaQuery.disableAnimationsOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x1F162A25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: accent),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Material(
                      color: Colors.transparent,
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: DashboardToast.dismiss,
                        mouseCursor: SystemMouseCursors.click,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(_icon, size: 19, color: accent),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (request.title != null) ...[
                                      Text(
                                        request.title!,
                                        textDirection: TextDirection.rtl,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                    ],
                                    AnimatedSwitcher(
                                      duration: disabled
                                          ? Duration.zero
                                          : const Duration(milliseconds: 160),
                                      switchInCurve: Curves.easeOutCubic,
                                      transitionBuilder: (child, animation) =>
                                          FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: const Offset(0, 0.15),
                                                end: Offset.zero,
                                              ).animate(animation),
                                              child: child,
                                            ),
                                          ),
                                      child: Text(
                                        request.message,
                                        key: ValueKey<int>(request.id),
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.start,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          height: 1.45,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.close,
                                  size: 15,
                                  color: AppTheme.textSecondary.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
