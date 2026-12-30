import 'package:material_ui/material_ui.dart';

import '../resources/app_assets.dart';

/// هوية بصرية عصرية هادئة للوحة إدارة تطبيق إسلامي، مع دعم RTL كامل.
class AppTheme {
  AppTheme._();

  // Driven by a deep emerald palette with warm gold highlights.
  static const Color primary = Color(0xFF0F5C4C);
  static const Color primaryBright = Color(0xFF177C65);
  static const Color primaryDeep = Color(0xFF093E34);
  static const Color primarySoft = Color(0xFFE6F3EF);
  static const Color primaryMist = Color(0xFFF1F8F5);
  static const Color accentGold = Color(0xFFC79B4D);
  static const Color accentGoldSoft = Color(0xFFFBF3E3);
  static const Color background = Color(0xFFF3F7F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE1E9E6);
  static const Color borderStrong = Color(0xFFCFDCD7);
  static const Color textPrimary = Color(0xFF122722);
  static const Color textSecondary = Color(0xFF5E736C);
  static const Color danger = Color(0xFFBE3D3D);
  static const Color warning = Color(0xFFB46C14);
  static const Color success = Color(0xFF168156);
  static const Color info = Color(0xFF2C7BC4);

  static const double cardRadius = 18;
  static const double controlRadius = 12;

  /// تدرج زمردي للترويسات والشريط الجانبي.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [primaryBright, primary, primaryDeep],
  );

  /// تدرج خلفية هادئ لمساحة المحتوى.
  static const LinearGradient canvasGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFF7FAF8), background, Color(0xFFEEF5F2)],
  );

  /// ظل ناعم متعدد الطبقات للبطاقات المرتفعة.
  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(color: Color(0x0D122722), blurRadius: 20, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x080F5C4C), blurRadius: 5, offset: Offset(0, 2)),
  ];

  /// ظل أقوى للبطاقات العائمة والدروج والتنبيهات.
  static const List<BoxShadow> elevatedShadow = <BoxShadow>[
    BoxShadow(color: Color(0x1F122722), blurRadius: 32, offset: Offset(0, 14)),
    BoxShadow(color: Color(0x120F5C4C), blurRadius: 10, offset: Offset(0, 3)),
  ];

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      onPrimary: Colors.white,
      secondary: accentGold,
      surface: surface,
      error: danger,
      surfaceContainerLowest: surface,
      surfaceContainerLow: background,
      onSurface: textPrimary,
    ),
    scaffoldBackgroundColor: background,
    fontFamily: AppAssets.fontRegular,
    fontFamilyFallback: const <String>['Tahoma', 'Arial', 'Segoe UI'],
    visualDensity: VisualDensity.comfortable,
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w700,
        fontSize: 26,
        color: textPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w700,
        fontSize: 20,
        color: textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w700,
        fontSize: 17,
        color: textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: textPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        color: textPrimary,
      ),
      bodyLarge: TextStyle(fontSize: 14, color: textPrimary),
      bodyMedium: TextStyle(fontSize: 13, color: textPrimary),
      bodySmall: TextStyle(fontSize: 12, color: textSecondary),
      labelLarge: TextStyle(
        fontFamily: AppAssets.fontBold,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: surface,
      foregroundColor: textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        fontFamily: AppAssets.fontBold,
        color: textPrimary,
      ),
      shape: Border(bottom: BorderSide(color: border, width: 1)),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF9FCFB),
      focusColor: primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: danger, width: 1.6),
      ),
      labelStyle: const TextStyle(
        color: textSecondary,
        fontSize: 13,
        fontFamily: AppAssets.fontRegular,
      ),
      hintStyle: TextStyle(
        color: textSecondary.withValues(alpha: 0.72),
        fontSize: 13,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            shadowColor: primary.withValues(alpha: 0.28),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
            textStyle: const TextStyle(
              fontFamily: AppAssets.fontBold,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
            side: BorderSide.none,
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return borderStrong;
              }
              if (states.contains(WidgetState.pressed)) return primaryDeep;
              if (states.contains(WidgetState.hovered)) return primaryBright;
              return primary;
            }),
            elevation: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) return 3;
              if (states.contains(WidgetState.pressed)) return 0;
              return 1;
            }),
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return Colors.white.withValues(alpha: 0.16);
              }
              if (states.contains(WidgetState.hovered)) {
                return Colors.white.withValues(alpha: 0.08);
              }
              return null;
            }),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            backgroundColor: surface,
            surfaceTintColor: Colors.transparent,
            side: const BorderSide(color: borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
            textStyle: const TextStyle(
              fontFamily: AppAssets.fontBold,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) return primaryMist;
              if (states.contains(WidgetState.pressed)) return primarySoft;
              return surface;
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) return primary;
              return textPrimary;
            }),
            side: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) {
                return const BorderSide(color: primary, width: 1.2);
              }
              return const BorderSide(color: borderStrong);
            }),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        textStyle: const TextStyle(
          fontFamily: AppAssets.fontBold,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return Colors.white70;
        return Colors.white;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return primary;
        return borderStrong;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? Colors.transparent
            : borderStrong;
      }),
      splashRadius: 22,
    ),
    dividerTheme: const DividerThemeData(color: border, space: 20),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: const Color(0x24162A25),
      barrierColor: const Color(0x520D211C),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
        fontFamily: AppAssets.fontBold,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 13,
        height: 1.6,
        color: textSecondary,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: primaryDeep,
        borderRadius: BorderRadius.circular(9),
        boxShadow: softShadow,
      ),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      waitDuration: const Duration(milliseconds: 300),
    ),
  );
}
