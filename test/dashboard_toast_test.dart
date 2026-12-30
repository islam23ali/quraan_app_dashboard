import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quraan_admin_dashboard/core/theme/app_theme.dart';
import 'package:quraan_admin_dashboard/core/widgets/dashboard_toast.dart';

class _ToastTrigger extends StatefulWidget {
  const _ToastTrigger(this.onReady);

  final void Function(BuildContext context) onReady;

  @override
  State<_ToastTrigger> createState() => _ToastTriggerState();
}

class _ToastTriggerState extends State<_ToastTrigger> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onReady(context);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  tearDown(() => DashboardToast.dismiss());

  testWidgets(
    'DashboardToast يظهر في أعلى يمين الشاشة ويستبدل التنبيه السابق',
    (WidgetTester tester) async {
      final size = tester.view.physicalSize / tester.view.devicePixelRatio;
      BuildContext? toastContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: _ToastTrigger((context) {
                toastContext = context;
                DashboardToast.success(context, 'تم حفظ الإعدادات');
              }),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('تم حفظ الإعدادات'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      final rect = tester.getRect(find.text('تم حفظ الإعدادات'));
      expect(rect.center.dx, greaterThan(size.width / 2));
      expect(rect.center.dy, lessThan(size.height / 2));

      // بطاقة التنبيه تاخذ ارتفاع محتواها فقط، لا ارتفاع الشاشة بالكامل.
      final cardRect = tester.getRect(
        find.ancestor(
          of: find.text('تم حفظ الإعدادات'),
          matching: find.byType(InkWell),
        ).first,
      );
      expect(cardRect.height, lessThan(160));
      expect(cardRect.width, lessThanOrEqualTo(420));

      DashboardToast.error(toastContext!, 'تعذّر الحفظ');
      await tester.pumpAndSettle();

      expect(find.text('تم حفظ الإعدادات'), findsNothing);
      expect(find.text('تعذّر الحفظ'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
