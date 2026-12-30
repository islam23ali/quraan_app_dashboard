import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_name_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_assets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dashboard_motion.dart';
import '../data/admin_repository.dart';

/// شاشة دخول المشرفين بالعربية مع توضيح طريقة منح الصلاحية لغير الأدمن.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isSigningOut = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  bool _credentialError = false;

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'يرجى إدخال البريد الإلكتروني';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'صيغة البريد الإلكتروني غير صحيحة';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'يرجى إدخال كلمة المرور';
    return null;
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _credentialError = false;
    });

    try {
      await ref
          .read(adminRepositoryProvider)
          .signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      // إعادة فحص الصلاحيات فوراً؛ التوجيه يتم تلقائياً عبر GoRouter redirect.
      ref.invalidate(adminAccessProvider);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = AppException.friendly(e);
          _credentialError = AppException.isCredentialError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearError() {
    if (_errorMessage == null && !_credentialError) return;
    setState(() {
      _errorMessage = null;
      _credentialError = false;
    });
  }

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(adminRepositoryProvider).signOut();
      ref.invalidate(adminAccessProvider);
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = AppException.friendly(e));
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appNameValue = ref.watch(appNameProvider).value?.trim();
    final appName = (appNameValue == null || appNameValue.isEmpty)
        ? DashboardConfig.defaultAppName
        : appNameValue;

    final adminAsync = ref.watch(adminAccessProvider);
    final access = adminAsync.value;

    final Widget cardContent;
    if (access != null && access.isAuthenticated && !access.isAdmin) {
      cardContent = _buildNonAdminContent(access, adminAsync);
    } else {
      cardContent = _buildLoginForm(appName, adminAsync);
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: AppBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: DashboardEntrance(
                    duration: const Duration(milliseconds: 420),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: AppTheme.elevatedShadow,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              right: 0,
                              left: 0,
                              child: Container(
                                height: 4,
                                color: AppTheme.accentGold,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(28),
                              child: cardContent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    IconData? icon,
    required String title,
    required String subtitle,
    bool showBismillah = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: icon == null
              ? const AppLogo(size: 72, radius: 20)
              : Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.28),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 36, color: Colors.white),
                ),
        ),
        const SizedBox(height: 14),
        if (showBismillah) ...[
          const BismillahBanner(height: 42),
          const SizedBox(height: 10),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppTheme.textSecondary,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.09),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 22, color: AppTheme.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تعذّر تسجيل الدخول',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.danger,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.danger,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(String appName, AsyncValue<AdminAccess> adminAsync) {
    final stateError = adminAsync.error;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(
            title: appName,
            subtitle: 'تسجيل دخول المشرفين — أدخل بيانات حسابك للمتابعة',
            showBismillah: true,
          ),
          const SizedBox(height: 24),
          if (_errorMessage != null) _buildLoginErrorBanner(_errorMessage!),
          if (stateError != null && _errorMessage == null) ...[
            _buildLoginErrorBanner(AppException.friendly(stateError)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => ref.invalidate(adminAccessProvider),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('إعادة فحص الجلسة'),
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextFormField(
            controller: _emailController,
            enabled: !_isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.username],
            onChanged: (_) => _clearError(),
            validator: _validateEmail,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              hintText: 'name@example.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            enabled: !_isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.password],
            onChanged: (_) => _clearError(),
            onFieldSubmitted: (_) {
              if (!_isLoading) _submit();
            },
            validator: _validatePassword,
            decoration: InputDecoration(
              errorText: _credentialError
                  ? 'تحقّق من البريد الإلكتروني وكلمة المرور'
                  : null,
              labelText: 'كلمة المرور',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? 'إظهار كلمة المرور'
                    : 'إخفاء كلمة المرور',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('تسجيل الدخول'),
            ),
          ),
          if (adminAsync.isLoading) ...[
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'جارٍ التحقق من حالة الجلسة الحالية...',
                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNonAdminContent(
    AdminAccess admin,
    AsyncValue<AdminAccess> adminAsync,
  ) {
    final error = adminAsync.error;
    final uid = admin.uid;
    final allowlistPath =
        '${DashboardConfig.adminAllowlistCollection}/${uid ?? '{uid}'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(
          icon: Icons.shield_outlined,
          title: 'الحساب لا يملك صلاحية مدير',
          subtitle: admin.email != null
              ? 'تم تسجيل الدخول بالحساب:\n${admin.email}'
              : 'تم تسجيل الدخول بنجاح، لكن هذا الحساب ليس ضمن المشرفين.',
        ),
        const SizedBox(height: 20),
        const InfoBanner(
          text: 'لا يمكنك فتح لوحة الإدارة أو تعديل أي إعداد قبل منح صلاحية الأدمن لهذا الحساب. اطلب من مالك المشروع تفعيل أحد الخيارين التاليين:',
          tone: 'warn',
        ),
        if (error != null)
          InfoBanner(text: AppException.friendly(error), tone: 'error'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'الطريقة الأولى: Custom Claim في Firebase Auth',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'إضافة Custom Claim عبر Firebase Admin SDK (أو Cloud Function إدارية) على الحساب بالقيمة التالية، ثم تسجيل الخروج والدخول مجدداً أو الضغط على إعادة التحقق:',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              _CodeBox(text: '{"${DashboardConfig.adminClaimKey}": true}'),
              if (DashboardConfig.allowAdminAllowlist) ...[
                const SizedBox(height: 18),
                const Text(
                  'الطريقة الثانية: قائمة المشرفين في Firestore',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'إنشاء مستند في Firestore بالمسار التالي (المعرّف الخاص بحسابك موضّح أدناه):',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 8),
                _CodeBox(text: allowlistPath),
                const SizedBox(height: 6),
                Text(
                  'المسار العام: ${DashboardConfig.adminAllowlistCollection}/{uid} — يجب أن تسمح قواعد أمان Firestore بقراءة هذا المستند للتحقق من الصلاحية.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    height: 1.6,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                const Text(
                  'ملاحظة: تفعيل القائمة البيضاء (admin_allowlist) معطّل حالياً في إعدادات اللوحة.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
              if (uid != null && uid.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'معرّف المستخدم (UID):',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  uid,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: adminAsync.isLoading
              ? null
              : () => ref.invalidate(adminAccessProvider),
          icon: adminAsync.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.refresh, size: 18),
          label: const Text('إعادة التحقق من الصلاحيات'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _isSigningOut ? null : _signOut,
          icon: const Icon(Icons.logout, size: 18),
          label: Text(_isSigningOut ? 'جارٍ تسجيل الخروج...' : 'تسجيل الخروج'),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          InfoBanner(text: _errorMessage!, tone: 'error'),
        ],
      ],
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
      ),
      child: SelectableText(
        text,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.left,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}
