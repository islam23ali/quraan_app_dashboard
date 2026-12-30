import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quraan_admin_dashboard/app/app.dart';
import 'package:quraan_admin_dashboard/features/auth/data/admin_repository.dart';

void main() {
  testWidgets(
    'DashboardApp loading state ignores a deep-link defaultRouteName on Web hot restart',
    (WidgetTester tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/app-config';
      final completer = Completer<AdminAccess>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminAccessProvider.overrideWith((ref) => completer.future),
          ],
          child: const DashboardApp(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(AdminAccess.unauthenticated());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      tester.platformDispatcher.defaultRouteNameTestValue = '/';
    },
  );
}
