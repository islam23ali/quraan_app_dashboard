import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/providers/app_name_provider.dart';
import '../../../core/providers/firebase_status_provider.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dashboard_motion.dart';
import '../../../core/widgets/dashboard_toast.dart';
import '../../app_config/data/app_config_repository.dart';
import '../../auth/data/admin_repository.dart';

/// إعدادات اسم التطبيق وحالة اتصال Firebase ومعلومات الإعداد غير السرية.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _appNameController = TextEditingController();
  bool _nameEdited = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _nameEdited) return;
      final name = ref.read(appNameProvider).value;
      if (name != null) _appNameController.text = name;
    });
  }

  @override
  void dispose() {
    _appNameController.dispose();
    super.dispose();
  }

  Future<void> _saveAppName(AdminAccess admin) async {
    final name = _appNameController.text.trim();
    if (name.isEmpty || name.length > 80) {
      _notify('اسم التطبيق يجب أن يكون بين 1 و80 حرفاً.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(appConfigRepositoryProvider)
          .setAppDisplayName(name, admin);
      _nameEdited = false;
      ref.invalidate(appNameProvider);
      _notify('تم حفظ اسم التطبيق');
    } catch (e) {
      _notify(AppException.friendly(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    DashboardToast.show(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final adminAsync = ref.watch(adminAccessProvider);
    final appNameAsync = ref.watch(appNameProvider);
    final statusAsync = ref.watch(firebaseStatusProvider);

    ref.listen<AsyncValue<String>>(appNameProvider, (_, next) {
      next.whenData((name) {
        if (!_nameEdited && mounted) _appNameController.text = name;
      });
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AsyncStateView<AdminAccess>(
        asyncValue: adminAsync,
        builder: (admin) =>
            _buildBody(context, admin, appNameAsync, statusAsync),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AdminAccess admin,
    AsyncValue<String> appNameAsync,
    AsyncValue<Map<String, ServiceStatus>> statusAsync,
  ) {
    final canWrite = admin.canWrite;
    final backendLabel = DashboardConfig.useRealtimeConfig
        ? 'Realtime Database'
        : 'Cloud Firestore';
    final authSourceLabel = switch (admin.source) {
      'custom_claim' => 'Custom Claim (${DashboardConfig.adminClaimKey})',
      'allowlist' => 'قائمة الأدمن في Firestore (allowlist)',
      _ => 'غير ممنوح',
    };

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 700 ? 12 : 24,
        vertical: 20,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: DashboardStagger(
            children: [
              const DashboardPageHeader(
                title: 'الإعدادات',
                eyebrow: 'اللوحة والاتصال',
                subtitle: 'اسم التطبيق وصلاحيات المشرف وحالة خدمات Firebase',
                icon: Icons.settings_outlined,
              ),
              const SizedBox(height: 14),
              SectionCard(
                title: 'اسم التطبيق',
                subtitle: 'الاسم الظاهر في شريط اللوحة العلوي',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!canWrite)
                      const InfoBanner(
                        tone: 'warn',
                        text: 'لا تملك صلاحية تعديل اسم التطبيق؛ الحقل للعرض فقط.',
                      ),
                    TextField(
                      controller: _appNameController,
                      enabled: canWrite && !_saving,
                      textDirection: TextDirection.rtl,
                      decoration: const InputDecoration(
                        labelText: 'اسم التطبيق',
                        helperText: 'من 1 إلى 80 حرفاً',
                      ),
                      onChanged: (_) => _nameEdited = true,
                    ),
                    if (appNameAsync is AsyncLoading && !appNameAsync.hasValue)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(),
                      ),
                    if (appNameAsync.hasError && !appNameAsync.hasValue)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'تعذّر تحميل الاسم الحالي؛ يُعرض الاسم الافتراضي.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: canWrite && !_saving
                          ? () => _saveAppName(admin)
                          : null,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ الاسم'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'حالة اتصال Firebase',
                subtitle: 'فحص فعلي لكل خدمة دون عرض أي بيانات حساسة',
                trailing: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(firebaseStatusProvider),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث الحالة'),
                ),
                child: AsyncStateView<Map<String, ServiceStatus>>(
                  asyncValue: statusAsync,
                  builder: (statusMap) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in statusMap.entries) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            StatusBadge(
                              label: _statusLabel(entry.value),
                              status: _statusTone(entry.value),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'معلومات الإعداد (غير سرية)',
                subtitle:
                    'أسماء المسارات ومصدر الصلاحية فقط، دون مفاتيح أو أسرار',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoRow(
                      label: 'معرف مشروع Firebase',
                      value: DashboardConfig.firebaseProjectId,
                    ),
                    _InfoRow(label: 'خلفية الإعدادات', value: backendLabel),
                    _InfoRow(
                      label: 'مصدر صلاحية الأدمن',
                      value: authSourceLabel,
                    ),
                    const SizedBox(height: 12),
                    if (!canWrite)
                      InfoBanner(tone: 'warn', text: _setupInstructions()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _setupInstructions() {
    final parts = <String>[
      'لتفعيل صلاحية الأدمن: امنح الحساب Custom Claim باسم '
          '«${DashboardConfig.adminClaimKey}» عبر Admin SDK أو Firebase Console، '
          'ثم أعد تسجيل الدخول.',
    ];
    if (DashboardConfig.allowAdminAllowlist) {
      parts.add(
        'أو أضف مستنداً بالمعرّف الخاص بك تحت مجموعة '
        '«${DashboardConfig.adminAllowlistCollection}» في Firestore كبديل مسموح به، '
        'مع الالتزام بقواعد الأمان على الخادم.',
      );
    }
    return parts.join('\n\n');
  }

  String _statusLabel(ServiceStatus status) => switch (status) {
    ServiceStatus.connected => 'متصل',
    ServiceStatus.configured => 'مُفعّل في البناء (لم يُتحقق من نشره)',
    ServiceStatus.error => 'خطأ في الاتصال',
    ServiceStatus.unavailable => 'غير مفعّل',
  };

  String _statusTone(ServiceStatus status) => switch (status) {
    ServiceStatus.connected => 'ok',
    ServiceStatus.configured => 'warn',
    ServiceStatus.error => 'error',
    ServiceStatus.unavailable => 'off',
  };
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
