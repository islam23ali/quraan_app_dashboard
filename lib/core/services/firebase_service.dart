import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../config/dashboard_config.dart';
import '../../firebase_options.dart';

/// حالة خدمات Firebase المعروضة في شاشة الإعدادات (دون أي بيانات حساسة).
enum ServiceStatus { connected, error, unavailable }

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

  /// فحص فعلي لكل خدمة عند فتح شاشة «إعدادات الاتصال».
  static Future<Map<String, ServiceStatus>> probeServices() async {
    final result = <String, ServiceStatus>{
      'Firebase Core': _initialized ? ServiceStatus.connected : ServiceStatus.error,
      'Authentication': ServiceStatus.unavailable,
      'Cloud Firestore': ServiceStatus.unavailable,
      'Realtime Database': ServiceStatus.unavailable,
      'Analytics': ServiceStatus.unavailable,
      'Notification Backend': DashboardConfig.notificationBackendReady
          ? ServiceStatus.connected
          : ServiceStatus.unavailable,
    };

    try {
      // قراءة خفيفة لا تعتمد على صلاحيات الكتابة.
      await firestore
          .collection(DashboardConfig.dashboardSettingsCollection)
          .doc(DashboardConfig.dashboardSettingsDocument)
          .get(const GetOptions(source: Source.server));
      result['Cloud Firestore'] = ServiceStatus.connected;
    } catch (_) {
      result['Cloud Firestore'] = ServiceStatus.error;
    }

    try {
      await database
          .ref(DashboardConfig.appConfigRtdbPath)
          .limitToFirst(1)
          .get();
      result['Realtime Database'] = ServiceStatus.connected;
    } catch (_) {
      result['Realtime Database'] = ServiceStatus.error;
    }

    try {
      await analytics.setAnalyticsCollectionEnabled(true);
      result['Analytics'] = ServiceStatus.connected;
    } catch (_) {
      result['Analytics'] = ServiceStatus.error;
    }

    try {
      // authStateChanges يبثّ حالة المستخدم دون أي طلب شبكة حساس.
      await auth.authStateChanges().first;
      result['Authentication'] = ServiceStatus.connected;
    } catch (_) {
      result['Authentication'] = ServiceStatus.error;
    }

    return result;
  }
}
