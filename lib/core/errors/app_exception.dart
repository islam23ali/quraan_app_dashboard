/// خطأ مُترجم للمستخدم مع رسالة عربية واضحة دون كشف بيانات حساسة.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  static String friendly(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('permission-denied') || text.contains('permission_denied')) {
      return 'تم رفض العملية: صلاحيات الأدمن غير مفعّلة أو قواعد الأمان تمنع الكتابة.';
    }
    if (text.contains('unauthenticated') || text.contains('user-null')) {
      return 'انتهت جلسة الدخول، يرجى تسجيل الدخول مجدداً.';
    }
    if (text.contains('network') || text.contains('unavailable')) {
      return 'تعذّر الاتصال بـ Firebase، تحقّق من الإنترنت وحالة الخدمات.';
    }
    if (text.contains('wrong-password') || text.contains('invalid-credential')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    }
    if (text.contains('email-not-enabled')) {
      return 'تسجيل الدخول بالبريد الإلكتروني غير مفعّل في Firebase Authentication.';
    }
    if (error is AppException) return error.message;
    return 'حدث خطأ غير متوقع: ${error.toString().replaceAll(RegExp(r'\{.*\}'), '')}';
  }

  @override
  String toString() => message;
}
