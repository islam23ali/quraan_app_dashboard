import 'package:material_ui/material_ui.dart';

import '../resources/app_assets.dart';
import '../theme/app_theme.dart';

/// شعار التطبيق المنسوخ من تطبيق الموبايل، مع إطار متدرّج وبديل آمن.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 44, this.radius = 12, super.key});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.primarySoft,
            border: Border.all(
              color: AppTheme.primary.withValues(alpha: 0.2),
              width: 1.2,
            ),
          ),
          child: Image.asset(
            AppAssets.appIcon,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: BoxDecoration(gradient: AppTheme.primaryGradient),
              child: Icon(
                Icons.menu_book_rounded,
                size: size * 0.55,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// البسملة من أصول التطبيق، ملوّنة بلون هادئ لتناسب الخلفية الفاتحة.
class BismillahBanner extends StatelessWidget {
  const BismillahBanner({
    this.height = 46,
    this.color = AppTheme.accentGold,
    super.key,
  });

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Image.asset(
        AppAssets.bismillah,
        height: height,
        width: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// خلفية زخرفية هادئة من صورة التطبيق مع تدرج لطيف يضمن وضوح النصوص.
class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.12,
            child: Image.asset(
              AppAssets.background,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: AppTheme.canvasGradient),
          ),
        ),
        Positioned(
          top: -110,
          left: -90,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primary.withValues(alpha: 0.06),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -130,
          right: -80,
          child: IgnorePointer(
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.accentGold.withValues(alpha: 0.07),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
