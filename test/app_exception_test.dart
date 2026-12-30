import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quraan_admin_dashboard/core/errors/app_exception.dart';

void main() {
  group('AppException.friendly', () {
    test('يوضّح خطأ كلمة المرور/بيانات الدخول برسالة عربية مفهومة', () {
      final error = FirebaseAuthException(
        code: 'firebase_auth/invalid-credential',
        message: 'Firebase: Error (auth/invalid-credential).',
      );

      final message = AppException.friendly(error);

      expect(message, contains('البريد الإلكتروني أو كلمة المرور غير صحيحة'));
      expect(message, contains('Caps Lock'));
      expect(message, isNot(contains('firebase_auth')));
      expect(AppException.isCredentialError(error), isTrue);
    });

    test('يتعامل مع FirebaseAuthException المعبّأة داخل AppException', () {
      final wrapped = AppException(
        'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
        cause: FirebaseAuthException(code: 'wrong-password'),
      );

      expect(AppException.isCredentialError(wrapped), isTrue);
      expect(AppException.friendly(wrapped), contains('غير صحيحة'));
    });

    test('يترجم حدّ المحاولات والشبكة وصلاحيات الأدمن', () {
      expect(
        AppException.friendly(
          FirebaseAuthException(code: 'too-many-requests'),
        ),
        contains('محاولات الدخول كثيرة'),
      );
      expect(
        AppException.friendly(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
        contains('تعذّر الاتصال'),
      );
      expect(
        AppException.friendly(
          Exception('FirebaseException([cloud-firestore/PERMISSION_DENIED])'),
        ),
        contains('صلاحيات الأدمن'),
      );
      expect(AppException.isCredentialError(Exception('other')), isFalse);
    });

    test('لا يكشف تفاصيل تقنية في الخطأ العام', () {
      final message = AppException.friendly(Exception('some internal stack'));
      expect(message, 'حدث خطأ غير متوقع، يرجى المحاولة مجدداً.');
    });
  });
}
