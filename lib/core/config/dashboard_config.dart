/// غير سري: إعدادات محلية تحدّد أسماء المسارات وطريقة الاتصال فقط.
/// لا تضع أي مفاتيح خاصة أو Service Account أو FCM Server Key هنا.
class DashboardConfig {
  DashboardConfig._();

  /// اسم التطبيق الظاهر في الشريط العلوي، قابل للتعديل لاحقاً من Firestore
  /// عبر مستند dashboard_settings/general.
  static const String defaultAppName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'لوحة إدارة تطبيق القرآن الكريم',
  );

  /// يجب أن يطابق مشروع Firebase المرتبط بتطبيق الموبايل.
  static const String firebaseProjectId = 'quraan-app-18d92';

  /// Custom Claim الذي يمنح صلاحية الأدمن (يُضبط من Firebase Console / Admin SDK).
  static const String adminClaimKey = 'admin';

  /// السماح أيضاً بقائمة أدمن محفوظة في Firestore تحت admin_allowlist/{uid}
  /// كبديل أو مكمّل للـ Custom Claim.
  static const bool allowAdminAllowlist = true;

  /// 'firestore' أو 'realtime'. مسارConfig يُقرأ ويُكتب حسب هذا الاختيار.
  static const String configBackend = String.fromEnvironment(
    'CONFIG_BACKEND',
    defaultValue: 'firestore',
  );

  static bool get useRealtimeConfig => configBackend == 'realtime';

  static const String appConfigCollection = 'app_config';
  static const String appConfigDocument = 'main';
  static const String appConfigRtdbPath = 'app_config';

  static const String featuresCollection = 'app_features';
  static const String notificationsCollection = 'notifications';
  static const String auditLogCollection = 'admin_audit_log';
  static const String configSnapshotsCollection = 'config_snapshots';
  static const String adminAllowlistCollection = 'admin_allowlist';
  static const String dashboardSettingsCollection = 'dashboard_settings';
  static const String dashboardSettingsDocument = 'general';

  /// نقطة نهاية Cloud Function آمنة لإرسال الإشعارات (Callable).
  /// فارغة افتراضياً => زر الإرسال معطّل حتى يتم نشر Backend آمن.
  /// مثال: 'us-central1' (Region) عند استخدام FirebaseFunctions.instanceFor(region: ...).
  static const String notificationFunctionRegion = String.fromEnvironment(
    'NOTIFICATION_FUNCTION_REGION',
    defaultValue: 'us-central1',
  );
  static const String notificationFunctionName = 'sendNotification';
  static const bool notificationBackendReady = bool.fromEnvironment(
    'NOTIFICATION_BACKEND_READY',
    defaultValue: false,
  );

  /// مواضيع FCM المسموحة فقط (تُطابق ALL_TOPICS في functions/src/index.ts).
  static const List<String> defaultTopics = <String>[
    'all_users',
    'android_users',
    'ios_users',
  ];

  /// مفاتيح الشاشات المسموحة لخيار التنقل في الإشعارات
  /// (تُطابق ALLOWED_NAVIGATION_KEYS في functions/src/index.ts).
  static const List<String> notificationNavigationKeys = <String>[
    'home',
    'quran',
    'azkar',
    'tasbeeh',
    'ramadan',
    'settings',
  ];

  /// تسميات عربية واضحة لمفاتيح التنقل المسموحة.
  static const Map<String, String> notificationNavigationLabels =
      <String, String>{
        'home': 'الرئيسية',
        'quran': 'القرآن الكريم',
        'azkar': 'الأذكار',
        'tasbeeh': 'التسبيح',
        'ramadan': 'رمضان',
        'settings': 'الإعدادات',
      };
}
