import * as admin from 'firebase-admin';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { setGlobalOptions } from 'firebase-functions/v2';

admin.initializeApp();
setGlobalOptions({ region: 'us-central1', maxInstances: 5 });

const ALLOWED_TOPICS = new Set(['all_users', 'android_users', 'ios_users']);
// يجب أن يطابق DashboardConfig.notificationNavigationKeys في الويب.
const ALLOWED_NAVIGATION_KEYS = new Set([
  'home',
  'quran',
  'azkar',
  'tasbeeh',
  'ramadan',
  'settings',
]);

function isPlainString(value: unknown, max: number): value is string {
  return typeof value === 'string' && value.trim().length > 0 && value.length <= max;
}

/**
 * Callable آمنة لإرسال إشعار FCM عبر HTTP v1 (Admin SDK).
 * لا تُخزّن أي Service Account JSON في المستودع؛ Cloud Function تستخدم
 * حساب الخدمة الافتراضي الخاص بمشروع Firebase.
 *
 * قبل تفعيل زر الإرسال في اللوحة:
 *  1) انشر هذه الدالة: firebase deploy --only functions:sendNotification
 *  2) اضبط NOTIFICATION_BACKEND_READY=true عند بناء الويب، أو فعّلها من إعدادات النشر.
 *  3) تأكد أن تطبيق الموبايل مشترك في الـ Topics المستهدفة.
 */
export const sendNotification = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError('unauthenticated', 'يجب تسجيل الدخول كأدمن.');
  }

  // التحقق على الخادم: Custom Claim أو مستند allowlist (لا يُعتمد على الواجهة).
  const claims = request.auth!.token as Record<string, unknown>;
  let isAdmin = claims['admin'] === true;
  if (!isAdmin) {
    const allowlist = await admin
      .firestore()
      .collection('admin_allowlist')
      .doc(uid)
      .get();
    isAdmin = allowlist.exists;
  }
  if (!isAdmin) {
    throw new HttpsError('permission-denied', 'صلاحية الأدمن غير ممنوحة.');
  }

  const data = (request.data ?? {}) as Record<string, unknown>;
  const title = data['title'];
  const body = data['body'];
  const topic = data['topic'];
  const notificationId = data['notification_id'];

  if (!isPlainString(title, 200) || !isPlainString(body, 2000)) {
    throw new HttpsError('invalid-argument', 'العنوان أو النص غير صالح.');
  }
  if (typeof topic !== 'string' || !ALLOWED_TOPICS.has(topic)) {
    throw new HttpsError(
      'invalid-argument',
      'الموضوع غير مدعوم. المواضيع المسموحة: all_users, android_users, ios_users.',
    );
  }
  if (data['scheduled_at']) {
    throw new HttpsError(
      'unimplemented',
      'الجدولة غير مفعّلة؛ تحتاج Backend موثوقاً للجدولة.',
    );
  }

  const imageUrl = typeof data['image_url'] === 'string' ? data['image_url'] : '';
  if (imageUrl) {
    let parsed: URL;
    try {
      parsed = new URL(imageUrl);
    } catch {
      throw new HttpsError('invalid-argument', 'رابط الصورة غير صالح.');
    }
    if (parsed.protocol !== 'https:') {
      throw new HttpsError('invalid-argument', 'رابط الصورة يجب أن يكون https.');
    }
  }

  const actionType = data['action_type'] ?? 'none';
  if (actionType !== 'none' && actionType !== 'navigate') {
    throw new HttpsError(
      'invalid-argument',
      'نوع الإجراء غير مدعوم؛ المسموح: none أو navigate.',
    );
  }
  let actionValue = '';
  if (actionType === 'navigate') {
    const requested = data['action_value'];
    if (typeof requested !== 'string' || !ALLOWED_NAVIGATION_KEYS.has(requested)) {
      throw new HttpsError(
        'invalid-argument',
        'مسار التنقل غير معروف. الشاشات المسموحة فقط: ' +
          Array.from(ALLOWED_NAVIGATION_KEYS).join('، '),
      );
    }
    actionValue = requested;
  }

  const platform =
    typeof data['platform'] === 'string' && ['all', 'android', 'ios'].includes(data['platform'])
      ? data['platform']
      : 'all';
  const type =
    typeof data['type'] === 'string' && data['type'].trim().length > 0
      ? data['type'].trim().slice(0, 40)
      : 'general';

  // حقل data بنصوص فقط ليعمل الاستلام في Foreground / Background / Terminated.
  const payload: Record<string, string> = {
    type,
    topic,
    platform,
    action_type: actionType === 'navigate' ? 'navigate' : 'none',
    action_value: actionType === 'navigate' ? actionValue : '',
  };

  const message: admin.messaging.Message = {
    topic,
    notification: {
      title: title.trim(),
      body: body.trim(),
      ...(imageUrl ? { imageUrl } : {}),
    },
    data: payload,
  };

  try {
    const messageId = await admin.messaging().send(message);
    if (typeof notificationId === 'string' && notificationId) {
      await admin
        .firestore()
        .collection('notifications')
        .doc(notificationId)
        .update({
          status: 'sent',
          fcm_message_id: messageId,
          sent_at: admin.firestore.FieldValue.serverTimestamp(),
        });
    }
    return { success: true, message_id: messageId, success_count: 1, failure_count: 0 };
  } catch (error) {
    const reason = error instanceof Error ? error.message : 'فشل إرسال FCM';
    if (typeof notificationId === 'string' && notificationId) {
      await admin
        .firestore()
        .collection('notifications')
        .doc(notificationId)
        .update({ status: 'failed', failure_reason: reason });
    }
    throw new HttpsError('internal', 'فشل الإرسال عبر FCM.', { reason });
  }
});
