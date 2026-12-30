import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quraan_admin_dashboard/core/theme/app_theme.dart';
import 'package:quraan_admin_dashboard/core/widgets/common_widgets.dart';
import 'package:quraan_admin_dashboard/core/widgets/dashboard_motion.dart';

void main() {
  testWidgets('مكونات التصميم الحديثة تبنى بلا أخطاء وتحافظ على RTL',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DashboardPageHeader(
                    title: 'نظرة عامة',
                    eyebrow: 'لوحة الإدارة',
                    subtitle: 'وصف مختصر',
                    icon: Icons.dashboard_outlined,
                  ),
                  const SizedBox(height: 12),
                  DashboardStatTile(
                    label: 'الإشعارات المرسلة',
                    value: '3',
                    icon: Icons.send_rounded,
                    tone: 'gold',
                  ),
                  SectionCard(
                    title: 'بطاقة قسم',
                    subtitle: 'وصف البطاقة',
                    icon: Icons.tune_rounded,
                    child: const Text('محتوى حقيقي'),
                  ),
                  DashboardQuickAction(
                    label: 'فتح الإعدادات',
                    icon: Icons.settings_outlined,
                    onPressed: () {},
                  ),
                  DashboardContentSwitcher(
                    routePath: '/dashboard',
                    child: const Text('صفحة أولى'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('نظرة عامة'), findsOneWidget);
    expect(find.text('الإشعارات المرسلة'), findsOneWidget);
    expect(find.text('محتوى حقيقي'), findsOneWidget);

    final tile = tester.getRect(
      find.ancestor(
        of: find.text('الإشعارات المرسلة'),
        matching: find.byType(DashboardHoverCard),
      ).first,
    );
    expect(tile.height, lessThan(140));
    expect(tile.width, greaterThan(200));
  });
}
