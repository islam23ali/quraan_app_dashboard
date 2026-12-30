import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quraan_admin_dashboard/core/theme/app_theme.dart';
import 'package:quraan_admin_dashboard/core/widgets/dashboard_motion.dart';

void main() {
  testWidgets(
    'DashboardEntrance reads MediaQuery after dependencies are available',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: DashboardEntrance(
              delay: Duration(milliseconds: 20),
              child: Text('لوحة الإدارة'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('لوحة الإدارة'), findsOneWidget);
    },
  );
}
