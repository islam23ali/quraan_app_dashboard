import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// حركة دخول هادئة (تلاشٍ + انزياح خفيف + تكبير بسيط) لمحتوى اللوحة.
///
/// تحترم [MediaQuery.disableAnimations] ولا تعيد الحركة عند إعادة بناء الواجهة.
class DashboardEntrance extends StatefulWidget {
  const DashboardEntrance({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 360),
    this.offset = const Offset(0, 0.03),
    this.beginScale = 0.985,
    this.curve = Curves.easeOutCubic,
    super.key,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;
  final double beginScale;
  final Curve curve;

  @override
  State<DashboardEntrance> createState() => _DashboardEntranceState();
}

class _DashboardEntranceState extends State<DashboardEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    if (widget.delay <= Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;

    final animation = CurvedAnimation(parent: _controller, curve: widget.curve);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: widget.offset,
          end: Offset.zero,
        ).animate(animation),
        child: ScaleTransition(
          scale: Tween<double>(
            begin: widget.beginScale,
            end: 1,
          ).animate(animation),
          child: widget.child,
        ),
      ),
    );
  }
}

/// يوزّع حركة الدخول على قائمة أقسام بفارق زمني قصير بينها.
class DashboardStagger extends StatelessWidget {
  const DashboardStagger({
    required this.children,
    this.stagger = const Duration(milliseconds: 55),
    this.initialDelay = Duration.zero,
    this.duration = const Duration(milliseconds: 340),
    super.key,
  });

  final List<Widget> children;
  final Duration stagger;
  final Duration initialDelay;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          DashboardEntrance(
            delay: initialDelay + stagger * i,
            duration: duration,
            child: children[i],
          ),
      ],
    );
  }
}

/// بطاقة تتفاعل بسلاسة مع مؤشر الفأرة على الشاشات الواسعة (ارتفاع وظل خفيف).
///
/// تحترم [MediaQuery.disableAnimations] ولا تؤثر على السلوك على اللمس.
class DashboardHoverCard extends StatefulWidget {
  const DashboardHoverCard({
    required this.child,
    this.enabled = true,
    this.borderRadius = 18,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final bool enabled;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  State<DashboardHoverCard> createState() => _DashboardHoverCardState();
}

class _DashboardHoverCardState extends State<DashboardHoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final interactive = widget.enabled && !disabled;
    final lift = interactive && _hovered;

    return MouseRegion(
      onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: interactive ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedContainer(
        duration: disabled ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: widget.padding,
        transform: Matrix4.translationValues(0, lift ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: lift
                ? AppTheme.primary.withValues(alpha: 0.24)
                : AppTheme.border,
          ),
          boxShadow: lift ? AppTheme.elevatedShadow : AppTheme.softShadow,
        ),
        child: widget.child,
      ),
    );
  }
}

/// انتقال سلس بين صفحات اللوحة عند تغيّر المسار، مع احترام إعداد تقليل الحركة.
class DashboardContentSwitcher extends StatelessWidget {
  const DashboardContentSwitcher({
    required this.routePath,
    required this.child,
    super.key,
  });

  final String routePath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: disabled ? Duration.zero : const Duration(milliseconds: 260),
      reverseDuration: disabled
          ? Duration.zero
          : const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        if (disabled) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.018),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey<String>(routePath), child: child),
    );
  }
}

/// نقطة حالة نابضة تستخدم في مؤشر اتصال Firebase.
class PulsingStatusDot extends StatefulWidget {
  const PulsingStatusDot({
    required this.color,
    required this.tooltip,
    this.onTap,
    this.size = 11,
    super.key,
  });

  final Color color;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;

  @override
  State<PulsingStatusDot> createState() => _PulsingStatusDotState();
}

class _PulsingStatusDotState extends State<PulsingStatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final pulse = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    return Center(
      child: Tooltip(
        message: widget.tooltip,
        child: InkWell(
          onTap: widget.onTap,
          customBorder: const CircleBorder(),
          mouseCursor: SystemMouseCursors.click,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!disabled)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: pulse,
                      builder: (_, _) {
                        final t = pulse.value;
                        return Container(
                          width: widget.size + 12 + 8 * t,
                          height: widget.size + 12 + 8 * t,
                          decoration: BoxDecoration(
                            color: widget.color.withValues(
                              alpha: 0.05 + 0.14 * (1 - t),
                            ),
                            shape: BoxShape.circle,
                          ),
                        );
                      },
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.surface, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.35),
                        blurRadius: 6,
                      ),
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

/// شريط تحميل متحرك بلطف بدل مؤشر دوار ثقيل في حالات الانتظار.
class DashboardShimmer extends StatefulWidget {
  const DashboardShimmer({
    this.height = 14,
    this.width = double.infinity,
    this.borderRadius = 8,
    super.key,
  });

  final double height;
  final double width;
  final double borderRadius;

  @override
  State<DashboardShimmer> createState() => _DashboardShimmerState();
}

class _DashboardShimmerState extends State<DashboardShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const base = Color(0xFFE7EFEC);
    const highlight = Color(0xFFF7FAF9);
    final disabled = MediaQuery.disableAnimationsOf(context);
    final shimmer = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    final shift = -0.8 + 1.6 * shimmer.value;

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        gradient: disabled
            ? null
            : LinearGradient(
                begin: Alignment(shift - 0.7, 0),
                end: Alignment(shift + 0.7, 0),
                colors: const [base, highlight, base],
              ),
      ),
    );
  }
}

/// هيكل تحميل مختصر يملأ مساحة المحتوى أثناء جلب بيانات Firebase.
class DashboardLoadingShimmer extends StatelessWidget {
  const DashboardLoadingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const DashboardShimmer(
                    width: 44,
                    height: 44,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DashboardShimmer(width: 180, height: 15),
                        SizedBox(height: 8),
                        DashboardShimmer(width: 260, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const DashboardShimmer(height: 92, borderRadius: 14),
              const SizedBox(height: 12),
              const DashboardShimmer(height: 62, borderRadius: 14),
              const SizedBox(height: 12),
              const DashboardShimmer(height: 62, borderRadius: 14),
            ],
          ),
        ),
      ),
    );
  }
}
