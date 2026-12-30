import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/firebase_service.dart';
import '../../auth/data/admin_repository.dart';
import '../domain/app_config_model.dart';

/// قراءة/كتابة إعدادات التطبيق مع سجل تدقيق ونسخة سابقة قبل كل تعديل.
/// المسار والخلفية (Firestore أو Realtime Database) قابلان للضبط في DashboardConfig.
class AppConfigRepository {
  AppConfigRepository({
    FirebaseFirestore? firestore,
    FirebaseDatabase? database,
  }) : _firestore = firestore ?? FirebaseService.firestore,
       _database = database ?? FirebaseService.database;

  final FirebaseFirestore _firestore;
  final FirebaseDatabase _database;

  Stream<AppConfigModel?> watchConfig() {
    if (DashboardConfig.useRealtimeConfig) {
      return _database.ref(DashboardConfig.appConfigRtdbPath).onValue.map((
        event,
      ) {
        final value = event.snapshot.value;
        if (value == null) return null;
        if (value is! Map) return null;
        return AppConfigModel.fromMap(Map<String, dynamic>.from(value));
      });
    }
    return _firestore
        .collection(DashboardConfig.appConfigCollection)
        .doc(DashboardConfig.appConfigDocument)
        .snapshots()
        .map(
          (snap) => snap.exists ? AppConfigModel.fromMap(snap.data()!) : null,
        );
  }

  /// قراءة واحدة مباشرة من الخادم (أو من RTDB) دون الاعتماد على cached stream.
  Future<AppConfigModel?> getConfig({bool forceServer = true}) async {
    try {
      return await _readConfig(forceServer: forceServer);
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<AppConfigModel?> _readConfig({required bool forceServer}) async {
    if (DashboardConfig.useRealtimeConfig) {
      final snap = await _database.ref(DashboardConfig.appConfigRtdbPath).get();
      final value = snap.value;
      if (value is! Map) return null;
      return AppConfigModel.fromMap(Map<String, dynamic>.from(value));
    }
    final snap = await _firestore
        .collection(DashboardConfig.appConfigCollection)
        .doc(DashboardConfig.appConfigDocument)
        .get(GetOptions(source: forceServer ? Source.server : Source.cache));
    return snap.exists ? AppConfigModel.fromMap(snap.data()!) : null;
  }

  /// يعيد النسخة الموثوقة التي وصلت من الخادم بعد الحفظ لتُبنى عليها الواجهة.
  Future<AppConfigModel?> saveConfig({
    required AppConfigModel previous,
    required AppConfigModel next,
    required AdminAccess admin,
  }) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بتعديل إعدادات التطبيق.');
    }
    final errors = next.validate();
    if (errors.isNotEmpty) {
      throw AppException(errors.join('\n'));
    }

    final metadata = ConfigMetadata(
      updatedAt: DateTime.now(),
      updatedByUid: admin.uid ?? '',
      updatedByEmail: admin.email ?? '',
    );
    final changedFields = next.changedFieldsFrom(previous);

    try {
      if (DashboardConfig.useRealtimeConfig) {
        await _saveToRealtime(previous, next, metadata, changedFields, admin);
      } else {
        await _saveToFirestore(previous, next, metadata, changedFields, admin);
      }
      return await _readConfig(forceServer: true);
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<void> _saveToFirestore(
    AppConfigModel previous,
    AppConfigModel next,
    ConfigMetadata metadata,
    Map<String, Map<String, dynamic>> changedFields,
    AdminAccess admin,
  ) async {
    final batch = _firestore.batch();
    batch.set(
      _firestore
          .collection(DashboardConfig.appConfigCollection)
          .doc(DashboardConfig.appConfigDocument),
      next.toMap(metadata: metadata),
    );

    // نسخة سابقة قابلة للمراجعة/الاسترجاع لاحقاً (لا يُنفّذ Rollback تلقائياً).
    batch.set(
      _firestore.collection(DashboardConfig.configSnapshotsCollection).doc(),
      {
        'resource':
            '${DashboardConfig.appConfigCollection}/${DashboardConfig.appConfigDocument}',
        'config': previous.toMap(),
        'created_at': FieldValue.serverTimestamp(),
        'created_by_uid': admin.uid,
      },
    );

    // سجل التدقيق يحتوي أسماء الحقول المتغيرة فقط، ولا يسجّل أي قيم سرية.
    batch.set(_firestore.collection(DashboardConfig.auditLogCollection).doc(), {
      'admin_uid': admin.uid,
      'admin_email': admin.email,
      'action': 'update_app_config',
      'resource':
          '${DashboardConfig.appConfigCollection}/${DashboardConfig.appConfigDocument}',
      'timestamp': FieldValue.serverTimestamp(),
      'changed_fields': changedFields,
    });
    await batch.commit();
  }

  Future<void> _saveToRealtime(
    AppConfigModel previous,
    AppConfigModel next,
    ConfigMetadata metadata,
    Map<String, Map<String, dynamic>> changedFields,
    AdminAccess admin,
  ) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final configMap = next.toMap(metadata: metadata)
      ..remove('updated_at')
      ..['updated_at'] = timestamp;
    // لا يُسمح بـ FieldValue.serverTimestamp() داخل RTDB؛ استخدم طابعاً رقمياً.
    final snapshotConfig = previous.toMap()..remove('updated_at');
    final previousTimestamp =
        previous.metadata?.updatedAt?.millisecondsSinceEpoch;
    if (previousTimestamp != null) {
      snapshotConfig['updated_at'] = previousTimestamp;
    }
    final updates = <String, dynamic>{
      DashboardConfig.appConfigRtdbPath: configMap,
      '${DashboardConfig.configSnapshotsCollection}/$timestamp': {
        'resource': DashboardConfig.appConfigRtdbPath,
        'config': snapshotConfig,
        'created_at': timestamp,
        'created_by_uid': admin.uid,
      },
    };
    final auditRef = _database.ref(DashboardConfig.auditLogCollection).push();
    updates['${DashboardConfig.auditLogCollection}/${auditRef.key}'] = {
      'admin_uid': admin.uid,
      'admin_email': admin.email,
      'action': 'update_app_config',
      'resource': DashboardConfig.appConfigRtdbPath,
      'timestamp': timestamp,
      'changed_fields': changedFields,
    };
    await _database.ref().update(updates);
  }

  Future<String> getAppDisplayName() async {
    try {
      final doc = await _firestore
          .collection(DashboardConfig.dashboardSettingsCollection)
          .doc(DashboardConfig.dashboardSettingsDocument)
          .get();
      final name = doc.data()?['app_name'];
      if (name is String && name.trim().isNotEmpty) return name.trim();
    } catch (_) {
      // يعود للاسم الافتراضي دون كشف تفاصيل الخطأ.
    }
    return DashboardConfig.defaultAppName;
  }

  Future<void> setAppDisplayName(String name, AdminAccess admin) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بتعديل إعدادات اللوحة.');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw const AppException('اسم التطبيق يجب أن يكون بين 1 و80 حرفاً.');
    }
    try {
      await _firestore
          .collection(DashboardConfig.dashboardSettingsCollection)
          .doc(DashboardConfig.dashboardSettingsDocument)
          .set({'app_name': trimmed}, SetOptions(merge: true));
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }
}

final appConfigRepositoryProvider = Provider<AppConfigRepository>(
  (ref) => AppConfigRepository(),
);

final appConfigStreamProvider = StreamProvider<AppConfigModel?>(
  (ref) => ref.watch(appConfigRepositoryProvider).watchConfig(),
);
