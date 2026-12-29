import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/firebase_service.dart';

class AdminAccess {
  const AdminAccess({
    required this.isAuthenticated,
    required this.isAdmin,
    this.uid,
    this.email,
    this.source,
  });

  factory AdminAccess.unauthenticated() =>
      const AdminAccess(isAuthenticated: false, isAdmin: false);

  final bool isAuthenticated;
  final bool isAdmin;
  final String? uid;
  final String? email;
  final String? source; // 'custom_claim' | 'allowlist'

  bool get canWrite => isAuthenticated && isAdmin;
}

/// لا توجد صلاحية أدمن ثابتة في كود الويب: تُتحقق من Custom Claim أو من
/// مستند allowlist في Firestore، وتُفرض أيضاً في Security Rules على الخادم.
class AdminRepository {
  AdminRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseService.auth;

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<AdminAccess> checkAdmin(User? user) async {
    if (user == null) return AdminAccess.unauthenticated();

    try {
      // forceRefresh: true لضمان قراءة أحدث Custom Claims بعد منحها.
      final token = await user.getIdTokenResult(true);
      if (token.claims?[DashboardConfig.adminClaimKey] == true) {
        return AdminAccess(
          isAuthenticated: true,
          isAdmin: true,
          uid: user.uid,
          email: user.email,
          source: 'custom_claim',
        );
      }

      if (DashboardConfig.allowAdminAllowlist) {
        if (DashboardConfig.useRealtimeConfig) {
          // مع خلفية RTDB تُتحقق القائمة من RTDB لتطابق قواعد الأمان هناك.
          final snap = await FirebaseService.database
              .ref('${DashboardConfig.adminAllowlistCollection}/${user.uid}')
              .get();
          if (snap.exists && snap.value == true) {
            return AdminAccess(
              isAuthenticated: true,
              isAdmin: true,
              uid: user.uid,
              email: user.email,
              source: 'allowlist',
            );
          }
        } else {
          final doc = await FirebaseService.firestore
              .collection(DashboardConfig.adminAllowlistCollection)
              .doc(user.uid)
              .get();
          if (doc.exists) {
            return AdminAccess(
              isAuthenticated: true,
              isAdmin: true,
              uid: user.uid,
              email: user.email,
              source: 'allowlist',
            );
          }
        }
      }

      return AdminAccess(
        isAuthenticated: true,
        isAdmin: false,
        uid: user.uid,
        email: user.email,
      );
    } catch (e) {
      throw AppException(AppException.friendly(e), cause: e);
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(),
);

final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(adminRepositoryProvider).authStateChanges(),
);

final adminAccessProvider = FutureProvider<AdminAccess>((ref) async {
  // إعادة التحقق عند أي تغيّر في جلسة الدخول باستخدام المستخدم الذي بثّه الـ Stream.
  final user = ref.watch(authStateProvider).value;
  return ref.read(adminRepositoryProvider).checkAdmin(user);
});
