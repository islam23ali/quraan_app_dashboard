import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../config/dashboard_config.dart';
import '../../firebase_options.dart';

/// حالة خدمات Firebase المعروضة في شاشة الإعدادات (دون أي بيانات حساسة).
enum ServiceStatus { connected, configured, error, unavailable }

class FirebaseService {
  FirebaseService._();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Firestore و RTDB يُهيّآن عند أول استخدام؛ لا نفتح اتصالاً هنا إلا عند الفحص.
    _initialized = true;
  }

  static bool get isInitialized => _initialized;

  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseDatabase get database => FirebaseDatabase.instance;
  static FirebaseAnalytics get analytics => FirebaseAnalytics.instance;

  /// فحص فعلي للخدمات المُستخدمة فقط عند فتح شاشة «إعدادات الاتصال».
  /// لا يُعرض كـ «خطأ» ما لم يُهيّأ أصلاً (مثل RTDB عند استخدام Firestore).
  static Future<Map<String, ServiceStatus>> probeServices() async {
    final result = <String, ServiceStatus>{
      'Firebase Core': _initialized ? ServiceStatus.connected : ServiceStatus.error,
      'Authentication': ServiceStatus.unavailable,
      'Cloud Firestore': ServiceStatus.unavailable,
      'Realtime Database': ServiceStatus.unavailable,
      'Analytics': ServiceStatus.unavailable,
      // مُعدّ في البناء فقط؛ نجاح الإرسال لا يُؤكّد إلا من استجابة الـ Function.
      'Notification Backend': DashboardConfig.notificationBackendReady
          ? ServiceStatus.configured
          : ServiceStatus.unavailable,
    };

    if (DashboardConfig.useRealtimeConfig) {
      try {
        await database.ref(DashboardConfig.appConfigRtdbPath).limitToFirst(1).get();
        result['Realtime Database'] = ServiceStatus.connected;
      } catch (_) {
        result['Realtime Database'] = ServiceStatus.error;
      }
    } else {
      try {
        // قراءة عامة وفق القواعد المقترحة، لا تتطلب تسجيل أدمن.
        await firestore
            .collection(DashboardConfig.appConfigCollection)
            .doc(DashboardConfig.appConfigDocument)
            .get(const GetOptions(source: Source.server));
        result['Cloud Firestore'] = ServiceStatus.connected;
      } catch (_) {
        result['Cloud Firestore'] = ServiceStatus.error;
      }
    }

    try {
      await analytics.setAnalyticsCollectionEnabled(true);
      result['Analytics'] = ServiceStatus.connected;
    } catch (_) {
      result['Analytics'] = ServiceStatus.error;
    }

    try {
      // يؤكد تهيئة مزوّد المصادقة دون كشف بيانات الجلسة.
      await auth.authStateChanges().first;
      result['Authentication'] = ServiceStatus.connected;
    } catch (_) {
      result['Authentication'] = ServiceStatus.error;
    }

    return result;
  }
}
