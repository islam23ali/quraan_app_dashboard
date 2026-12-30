import 'package:flutter_test/flutter_test.dart';
import 'package:quraan_admin_dashboard/core/config/dashboard_config.dart';
import 'package:quraan_admin_dashboard/features/notifications/domain/notification_models.dart';

void main() {
  NotificationDraft draft({
    String topic = 'all_users',
    String actionType = 'none',
    String actionValue = '',
    String imageUrl = '',
    String title = 'عنوان الإشعار',
    String body = 'نص الإشعار',
  }) =>
      NotificationDraft(
        title: title,
        body: body,
        targetAudience: topic,
        platform: 'all',
        topic: topic,
        imageUrl: imageUrl,
        actionType: actionType,
        actionValue: actionValue,
      );

  group('NotificationDraft validation', () {
    test('المواضيع الثلاثة المسموحة فقط مقبولة', () {
      for (final topic in DashboardConfig.defaultTopics) {
        expect(draft(topic: topic).validate(), isEmpty, reason: topic);
      }
      expect(draft(topic: 'custom_topic').validate(), isNotEmpty);
      expect(draft(topic: '').validate(), isNotEmpty);
    });

    test('مفاتيح التنقل المسموحة فقط مقبولة عند action_type = navigate', () {
      for (final key in DashboardConfig.notificationNavigationKeys) {
        expect(
          draft(actionType: 'navigate', actionValue: key).validate(),
          isEmpty,
          reason: key,
        );
      }
      expect(
        draft(actionType: 'navigate', actionValue: '/unknown_route').validate(),
        anyOf(contains(contains('مسار التنقل غير معروف'))),
      );
      expect(
        draft(actionType: 'navigate', actionValue: '').validate(),
        isNotEmpty,
      );
    });

    test('أنواع الإجراءات غير المعروفة مرفوضة', () {
      expect(draft(actionType: 'deeplink', actionValue: 'home').validate(),
          isNotEmpty);
      expect(draft(actionType: 'url', actionValue: 'https://x.com').validate(),
          isNotEmpty);
    });

    test('رابط الصورة يجب أن يكون HTTPS', () {
      expect(draft(imageUrl: 'https://example.com/img.png').validate(), isEmpty);
      expect(draft(imageUrl: 'http://example.com/img.png').validate(),
          isNotEmpty);
      expect(draft(imageUrl: 'not-a-url').validate(), isNotEmpty);
    });

    test('حدود العنوان والنص', () {
      expect(draft(title: 'أ' * 201).validate(), isNotEmpty);
      expect(draft(body: 'ب' * 2001).validate(), isNotEmpty);
      expect(draft(title: 'أ' * 200, body: 'ب' * 2000).validate(), isEmpty);
    });

    test('data payload نصوص فقط ويحمل action_type و action_value', () {
      final payload = draft(
        topic: 'android_users',
        actionType: 'navigate',
        actionValue: 'ramadan',
      ).buildDataPayload();
      expect(payload['action_type'], 'navigate');
      expect(payload['action_value'], 'ramadan');
      expect(payload['topic'], 'android_users');
      expect(payload['platform'], 'all');

      final nonePayload = draft(actionType: 'none').buildDataPayload();
      expect(nonePayload['action_type'], 'none');
      expect(nonePayload['action_value'], '');
    });
  });
}
