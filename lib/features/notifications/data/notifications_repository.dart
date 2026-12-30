import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/firebase_service.dart';
import '../../auth/data/admin_repository.dart';
import '../domain/notification_models.dart';

/// إدارة مسودات وسجل الإشعارات.
/// الإرسال الحقيقي يتم فقط عبر Cloud Function Callable محمية، ولا يُبلّغ عن نجاح
/// إلا بعد استجابة حقيقية من Backend.
class NotificationsRepository {
  NotificationsRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? firebaseFunctions,
  }) : _firestore = firestore ?? FirebaseService.firestore,
       _functions = firebaseFunctions;

  final FirebaseFirestore _firestore;
  final FirebaseFunctions? _functions;

  bool get canSend => DashboardConfig.notificationBackendReady;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(DashboardConfig.notificationsCollection);

  Stream<List<NotificationDraft>> watchHistory() => _collection
      .orderBy('created_at', descending: true)
      .limit(50)
      .snapshots()
      .map((snap) => snap.docs.map(NotificationDraft.fromDoc).toList());

  Future<String> saveDraft(NotificationDraft draft, AdminAccess admin) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بإنشاء الإشعارات.');
    }
    final errors = draft.validate();
    if (errors.isNotEmpty) throw AppException(errors.join('\n'));
    try {
      final doc = await _collection.add({
        ...draft.toMap(),
        'created_by_uid': admin.uid,
        'created_by_email': admin.email,
        'status': NotificationStatus.draft.firestoreValue,
      });
      await _audit(admin, 'create_notification_draft', doc.path);
      return doc.id;
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  /// يُرسل عبر Callable Cloud Function فقط عندما يكون Backend مفعّلاً ومختبراً.
  /// يُسجّل حالة sent أو failed بناءً على النتيجة الحقيقية للـ Backend.
  Future<NotificationDraft> send({
    required NotificationDraft draft,
    required AdminAccess admin,
  }) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بإرسال الإشعارات.');
    }
    if (!canSend) {
      throw const AppException(
        'الإرسال معطّل: يجب إعداد Cloud Function آمنة أولاً '
        '(لا يُرسل FCM مباشرة من Flutter Web).',
      );
    }
    final errors = draft.validate();
    if (errors.isNotEmpty) throw AppException(errors.join('\n'));

    final functions =
        _functions ??
        FirebaseFunctions.instanceFor(
          region: DashboardConfig.notificationFunctionRegion,
        );
    final callable = functions.httpsCallable(
      DashboardConfig.notificationFunctionName,
    );

    DocumentReference<Map<String, dynamic>>? record;
    try {
      record = draft.id.isEmpty ? _collection.doc() : _collection.doc(draft.id);
      await record.set({
        ...draft.toMap(),
        'created_by_uid': admin.uid,
        'created_by_email': admin.email,
        'status': NotificationStatus.draft.firestoreValue,
      }, SetOptions(merge: true));

      final response = await callable.call<Map<String, dynamic>>({
        'title': draft.title.trim(),
        'body': draft.body.trim(),
        'topic': draft.topic.trim(),
        'platform': draft.platform,
        if (draft.imageUrl.trim().isNotEmpty)
          'image_url': draft.imageUrl.trim(),
        'type': draft.type,
        'action_type': draft.actionType,
        'action_value': draft.actionValue.trim(),
        'notification_id': record.id,
      });
      final data = response.data;
      if (data['success'] != true) {
        throw AppException(
          (data['error'] ?? 'لم يُؤكد الـ Backend نجاح الإرسال.').toString(),
        );
      }

      await record.update({
        'status': NotificationStatus.sent.firestoreValue,
        'sent_at': FieldValue.serverTimestamp(),
        'success_count': data['success_count'],
        'failure_count': data['failure_count'],
      });
      // فشل سجل التدقيق لا يجب أن يحوّل إرسالاً ناجحاً إلى «فشل».
      try {
        await _audit(admin, 'send_notification', record.path);
      } catch (_) {
        // يُبلّغ عنه في سجل الخادم، ولا يغيّر حالة الإشعار المُرسل.
      }
      return draft.copyWithStatus(NotificationStatus.sent);
    } catch (e) {
      if (record != null) {
        try {
          await record.update({
            'status': NotificationStatus.failed.firestoreValue,
            'failure_reason': AppException.friendly(e),
          });
        } catch (_) {
          // لا نُخفي الخطأ الأصلي إذا تعذّر تحديث السجل.
        }
      }
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<void> _audit(AdminAccess admin, String action, String resource) {
    return _firestore.collection(DashboardConfig.auditLogCollection).add({
      'admin_uid': admin.uid,
      'admin_email': admin.email,
      'action': action,
      'resource': resource,
      'timestamp': FieldValue.serverTimestamp(),
      'changed_fields': {
        'status': {'changed': true},
      },
    });
  }
}

extension on NotificationDraft {
  NotificationDraft copyWithStatus(NotificationStatus status) =>
      NotificationDraft(
        id: id,
        title: title,
        body: body,
        targetAudience: targetAudience,
        platform: platform,
        topic: topic,
        imageUrl: imageUrl,
        type: type,
        actionType: actionType,
        actionValue: actionValue,
        scheduledAt: scheduledAt,
        status: status,
        createdAt: createdAt,
        failureReason: failureReason,
      );
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(),
);

final notificationsHistoryProvider = StreamProvider<List<NotificationDraft>>(
  (ref) => ref.watch(notificationsRepositoryProvider).watchHistory(),
);
