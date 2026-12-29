import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quraan_admin_dashboard/core/theme/app_theme.dart';

void main() {
  testWidgets(
    'AppTheme.light builds a MaterialApp with RTL Directionality without Firebase',
    (WidgetTester tester) async {
      TextDirection? textDirection;
      Color? primaryColor;
      Color? scaffoldBackground;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  textDirection = Directionality.of(context);
                  primaryColor = Theme.of(context).colorScheme.primary;
                  scaffoldBackground =
                      Theme.of(context).scaffoldBackgroundColor;
                  return const Text(
                    'لوحة الإدارة',
                    textDirection: TextDirection.rtl,
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(textDirection, TextDirection.rtl);
      expect(primaryColor, AppTheme.primary);
      expect(scaffoldBackground, AppTheme.background);
      expect(find.text('لوحة الإدارة'), findsOneWidget);
    },
  );
}
