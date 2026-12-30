import 'package:firebase_auth/firebase_auth.dart';

/// خطأ مُترجم للمستخدم مع رسالة عربية واضحة دون كشف بيانات حساسة.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  static const String _invalidCredentials =
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. تحقّق من كتابة كلمة المرور '
      'بدون مسافات زائدة، ومن حالة Caps Lock ولغة لوحة المفاتيح.';

  /// يقرأ رمز خطأ Firebase Auth بدقة إن وُجد، وإلا يبحث عنه في نص الخطأ.
  static String? _codeOf(Object error) {
    if (error is FirebaseAuthException) {
      return error.code.toLowerCase().replaceFirst('firebase_auth/', '');
    }
    if (error is AppException && error.cause != null) {
      final fromCause = _codeOf(error.cause!);
      if (fromCause != null) return fromCause;
    }
    final text = error.toString().toLowerCase();
    final match = RegExp(
      r'(?:firebase_auth/|auth/|firebase:\s*error\s*\(auth/)([a-z-]+)',
    ).firstMatch(text);
    if (match != null) return match.group(1);
    if (text.contains('invalid_login_credentials')) return 'invalid-credential';
    return null;
  }

  /// true إذا كان الخطأ متعلقاً ببيانات الدخول (البريد/كلمة المرور).
  static bool isCredentialError(Object error) {
    final code = _codeOf(error);
    if (code == null) return false;
    return const {
      'wrong-password',
      'invalid-credential',
      'user-not-found',
      'invalid-email',
    }.contains(code);
  }

  static String friendly(Object error) {
    final code = _codeOf(error);

    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return _invalidCredentials;
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة، راجع البريد المدخل.';
      case 'email-already-in-use':
        return 'هذا البريد الإلكتروني مسجّل مسبقاً.';
      case 'user-disabled':
        return 'تم تعطيل هذا الحساب، تواصل مع مالك المشروع.';
      case 'too-many-requests':
        return 'محاولات الدخول كثيرة جداً؛ انتظر قليلاً ثم أعد المحاولة.';
      case 'network-request-failed':
        return 'تعذّر الاتصال بـ Firebase، تحقّق من الإنترنت ثم أعد المحاولة.';
      case 'operation-not-allowed':
      case 'email-not-enabled':
      case 'admin-restricted-operation':
        return 'تسجيل الدخول بالبريد الإلكتروني غير مفعّل في Firebase Authentication.';
      case 'weak-password':
        return 'كلمة المرور ضعيفة جداً.';
      case 'web-context-lost':
      case 'popup-closed-by-user':
        return 'انقطعت جلسة المتصفح، أعد تحميل الصفحة وحاول مجدداً.';
    }

    if (error is AppException) return error.message;

    final text = error.toString().toLowerCase();
    if (text.contains('permission-denied') ||
        text.contains('permission_denied')) {
      return 'تم رفض العملية: صلاحيات الأدمن غير مفعّلة أو قواعد الأمان تمنع الكتابة.';
    }
    if (text.contains('unauthenticated') || text.contains('user-null')) {
      return 'انتهت جلسة الدخول، يرجى تسجيل الدخول مجدداً.';
    }
    if (text.contains('network') || text.contains('unavailable')) {
      return 'تعذّر الاتصال بـ Firebase، تحقّق من الإنترنت وحالة الخدمات.';
    }
    return 'حدث خطأ غير متوقع، يرجى المحاولة مجدداً.';
  }

  @override
  String toString() => message;
}
