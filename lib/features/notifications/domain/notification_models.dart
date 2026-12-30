import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/dashboard_config.dart';

enum NotificationStatus { draft, scheduled, sent, failed }

extension NotificationStatusX on NotificationStatus {
  String get label => switch (this) {
    NotificationStatus.draft => 'مسودة',
    NotificationStatus.scheduled => 'مجدول',
    NotificationStatus.sent => 'تم الإرسال',
    NotificationStatus.failed => 'فشل الإرسال',
  };

  String get firestoreValue => name;

  static NotificationStatus fromString(String? value) =>
      NotificationStatus.values.firstWhere(
        (e) => e.name == value,
        orElse: () => NotificationStatus.draft,
      );
}

/// نموذج إشعار يُحفظ كمسودة/سجل في Firestore.
/// الإرسال الفعلي لا يحدث من المتصفح بل عبر Cloud Function آمنة.
class NotificationDraft {
  const NotificationDraft({
    this.id = '',
    required this.title,
    required this.body,
    required this.targetAudience,
    required this.platform,
    this.topic = 'all_users',
    this.imageUrl = '',
    this.type = 'general',
    this.actionType = 'none',
    this.actionValue = '',
    this.scheduledAt,
    this.status = NotificationStatus.draft,
    this.createdAt,
    this.failureReason = '',
  });

  final String id;
  final String title;
  final String body;
  final String targetAudience; // 'all_users' | 'android_users' | 'ios_users'
  final String platform; // 'all' | 'android' | 'ios'
  final String topic; // واحدة من DashboardConfig.defaultTopics فقط
  final String imageUrl;
  final String type;
  final String actionType; // 'none' | 'navigate'
  final String actionValue; // عند navigate: مفتاح من DashboardConfig.notificationNavigationKeys
  final DateTime? scheduledAt;
  final NotificationStatus status;
  final DateTime? createdAt;
  final String failureReason;

  Map<String, dynamic> toMap() => {
    'title': title.trim(),
    'body': body.trim(),
    'target_audience': targetAudience,
    'platform': platform,
    'topic': topic.trim(),
    'image_url': imageUrl.trim(),
    'type': type,
    'action_type': actionType,
    'action_value': actionValue.trim(),
    'scheduled_at': scheduledAt?.toIso8601String(),
    'status': status.firestoreValue,
    'created_at': FieldValue.serverTimestamp(),
    if (failureReason.isNotEmpty) 'failure_reason': failureReason,
  };

  factory NotificationDraft.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? <String, dynamic>{};
    return NotificationDraft(
      id: doc.id,
      title: (d['title'] ?? '').toString(),
      body: (d['body'] ?? '').toString(),
      targetAudience: (d['target_audience'] ?? 'all_users').toString(),
      platform: (d['platform'] ?? 'all').toString(),
      topic: (d['topic'] ?? 'all_users').toString(),
      imageUrl: (d['image_url'] ?? '').toString(),
      type: (d['type'] ?? 'general').toString(),
      actionType: (d['action_type'] ?? 'none').toString(),
      actionValue: (d['action_value'] ?? '').toString(),
      scheduledAt: DateTime.tryParse((d['scheduled_at'] ?? '').toString()),
      status: NotificationStatusX.fromString(d['status']?.toString()),
      createdAt: d['created_at'] is Timestamp
          ? (d['created_at'] as Timestamp).toDate()
          : null,
      failureReason: (d['failure_reason'] ?? '').toString(),
    );
  }

  List<String> validate() {
    final errors = <String>[];
    if (title.trim().isEmpty) {
      errors.add('عنوان الإشعار مطلوب.');
    } else if (title.trim().length > 200) {
      errors.add('عنوان الإشعار يجب ألا يتجاوز 200 حرف.');
    }
    if (body.trim().isEmpty) {
      errors.add('نص الإشعار مطلوب.');
    } else if (body.trim().length > 2000) {
      errors.add('نص الإشعار يجب ألا يتجاوز 2000 حرف.');
    }
    if (!DashboardConfig.defaultTopics.contains(topic.trim())) {
      errors.add(
        'الموضوع (Topic) غير مسموح. المواضيع المتاحة فقط: '
        '${DashboardConfig.defaultTopics.join('، ')}.',
      );
    }
    if (imageUrl.trim().isNotEmpty) {
      final uri = Uri.tryParse(imageUrl.trim());
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        errors.add('رابط الصورة يجب أن يكون https:// صالحاً.');
      }
    }
    if (actionType != 'none' && actionType != 'navigate') {
      errors.add('نوع الإجراء غير مدعوم. اختر «بدون إجراء» أو «فتح شاشة».');
    }
    if (actionType == 'navigate' &&
        !DashboardConfig.notificationNavigationKeys.contains(
          actionValue.trim(),
        )) {
      errors.add(
        'مسار التنقل غير معروف. الشاشات المسموحة فقط: '
        '${DashboardConfig.notificationNavigationKeys.join('، ')}.',
      );
    }
    if (scheduledAt != null && scheduledAt!.isBefore(DateTime.now())) {
      errors.add('وقت الجدولة يجب أن يكون في المستقبل.');
    }
    return errors;
  }

  /// بيانات تُرسل داخل حقل data في رسالة FCM v1 (كل القيم نصوص فقط).
  /// يتولى تطبيق الموبايل تنفيذ التنقل عند استلامها في Foreground/Background/Terminated.
  Map<String, String> buildDataPayload() => <String, String>{
    'type': type.trim().isEmpty ? 'general' : type.trim(),
    'topic': topic.trim(),
    'platform': platform.trim().isEmpty ? 'all' : platform.trim(),
    'action_type': actionType == 'navigate' ? 'navigate' : 'none',
    'action_value': actionType == 'navigate' ? actionValue.trim() : '',
  };
}
