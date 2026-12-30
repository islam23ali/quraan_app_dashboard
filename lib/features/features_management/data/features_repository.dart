import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/firebase_service.dart';
import '../../auth/data/admin_repository.dart';
import '../domain/feature_item_model.dart';

class FeaturesRepository {
  FeaturesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseService.firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(DashboardConfig.featuresCollection);

  Stream<List<FeatureItem>> watchFeatures() => _collection
      .orderBy('sort_order')
      .snapshots()
      .map((snap) => snap.docs.map(FeatureItem.fromDoc).toList());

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

  Future<void> upsert(FeatureItem item, AdminAccess admin) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بإدارة الأقسام.');
    }
    if (item.title.trim().isEmpty) {
      throw const AppException('عنوان القسم مطلوب.');
    }
    try {
      final ref = item.id.isEmpty
          ? _collection.doc()
          : _collection.doc(item.id);
      await ref.set(item.toMap(), SetOptions(merge: true));
      await _audit(admin, 'upsert_feature', ref.path);
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<void> delete(String id, AdminAccess admin) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بحذف الأقسام.');
    }
    try {
      final ref = _collection.doc(id);
      await ref.delete();
      await _audit(admin, 'delete_feature', ref.path);
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<void> saveOrder(List<FeatureItem> items, AdminAccess admin) async {
    if (!admin.canWrite) {
      throw const AppException('غير مصرح لك بترتيب الأقسام.');
    }
    try {
      final batch = _firestore.batch();
      for (var i = 0; i < items.length; i++) {
        batch.update(_collection.doc(items[i].id), {
          'sort_order': i,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      await _audit(
        admin,
        'reorder_features',
        DashboardConfig.featuresCollection,
      );
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }
}

final featuresRepositoryProvider = Provider<FeaturesRepository>(
  (ref) => FeaturesRepository(),
);

final featuresStreamProvider = StreamProvider<List<FeatureItem>>(
  (ref) => ref.watch(featuresRepositoryProvider).watchFeatures(),
);
