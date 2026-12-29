import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/data/admin_repository.dart';
import '../data/app_config_repository.dart';
import '../domain/app_config_model.dart';

final RegExp _featureKeyPattern = RegExp(r'^[a-z_]+$');

/// شاشة إدارة إعدادات التطبيق مع نموذج محلي لا يحفظ تلقائياً عند التعديل.
class AppConfigScreen extends ConsumerStatefulWidget {
  const AppConfigScreen({super.key});

  @override
  ConsumerState<AppConfigScreen> createState() => _AppConfigScreenState();
}

class _AppConfigScreenState extends ConsumerState<AppConfigScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _ConfigTextControllers _controllers = _ConfigTextControllers();
  final TextEditingController _newFeatureKeyController =
      TextEditingController();

  bool _formInitialized = false;
  bool _isEmptyDraft = false;
  bool _isProcessing = false;
  bool _isSaving = false;

  bool _appForceUpdate = false;
  bool _appIsDev = false;
  bool _appIsMaintenance = false;
  bool _appShowDialog = false;

  bool _androidForceUpdate = false;
  bool _androidShowDialog = false;
  bool _iosForceUpdate = false;
  bool _iosShowDialog = false;

  Map<String, bool> _features = <String, bool>{'enable_payment': false};
  bool _newFeatureEnabled = false;
  bool _obscureMapsApiKey = true;
  String? _featureKeyError;
  List<String> _validationErrors = const <String>[];

  /// آخر نسخة وصلت من البث (تُستخدم للبيانات الوصفية دون لمس حقول المستخدم).
  AppConfigModel? _latestStreamConfig;

  /// النسخة المرجعية التي بُني عليها النموذج الحالي (تُستخدم في المقارنة والحفظ).
  AppConfigModel? _baselineConfig;

  @override
  void initState() {
    super.initState();
    unawaited(initializeDateFormatting('ar'));
  }

  @override
  void dispose() {
    _controllers.dispose();
    _newFeatureKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AppConfigModel?>>(appConfigStreamProvider, (_, next) {
      final config = next.value;
      if (config == null || !mounted) return;
      setState(() {
        _latestStreamConfig = config;
        if (!_formInitialized) {
          _applyConfigToForm(config);
          _baselineConfig = config;
          _formInitialized = true;
          _isEmptyDraft = false;
        }
      });
    });

    final configAsync = ref.watch(appConfigStreamProvider);
    final adminAsync = ref.watch(adminAccessProvider);

    // تهيئة الحقول مرة واحدة فقط إن كانت البيانات متاحة بالفعل عند أول بناء.
    final currentStreamConfig = configAsync.value;
    if (currentStreamConfig != null) {
      _latestStreamConfig = currentStreamConfig;
      if (!_formInitialized) {
        _applyConfigToForm(currentStreamConfig);
        _baselineConfig = currentStreamConfig;
        _formInitialized = true;
        _isEmptyDraft = false;
      }
    }

    final admin = switch (adminAsync) {
      AsyncData<AdminAccess>(:final value) => value,
      _ => null,
    };
    final canWrite = admin?.canWrite ?? false;
    final readOnly = !canWrite || _isProcessing;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 1024;
              return SingleChildScrollView(
                padding: EdgeInsets.all(isWide ? 24 : 14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1440),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(canWrite: canWrite, isWide: isWide),
                          const SizedBox(height: 16),
                          if (!canWrite)
                            const InfoBanner(
                              text: 'صلاحية الكتابة غير مفعّلة',
                              tone: 'warn',
                            ),
                          if (adminAsync.asError case final errorState?
                              when admin == null)
                            InfoBanner(
                              text: AppException.friendly(errorState.error),
                              tone: 'error',
                            ),
                          if (_formInitialized && _isEmptyDraft && canWrite)
                            const InfoBanner(
                              text: 'أنت تعدّل نموذجاً جديداً لم يُحفظ بعد؛ لن تُطبّق القيم على التطبيق إلا بعد الضغط على زر الحفظ.',
                              tone: 'info',
                            ),
                          if (_formInitialized && configAsync.asError != null)
                            InfoBanner(
                              text:
                                  'تعذّر تحديث الإعدادات من الخادم؛ التعديلات غير المحفوظة ما زالت محفوظة محلياً في النموذج. ${_streamErrorText(configAsync)}',
                              tone: 'warn',
                            ),
                          ..._buildBody(
                            configAsync: configAsync,
                            canWrite: canWrite,
                            readOnly: readOnly,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({required bool canWrite, required bool isWide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'إعدادات التطبيق',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isWide
                        ? 'إدارة روابط الخوادم وأوضاع التشغيل والمنصات والميزات والرسائل والإصدارات من مكان واحد.'
                        : 'إدارة إعدادات تشغيل التطبيق ومزاياه ورسائله.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            StatusBadge(
              label: canWrite ? 'الكتابة متاحة' : 'قراءة فقط',
              status: canWrite ? 'ok' : 'warn',
            ),
          ],
        ),
        if (_metadataWidget() case final metadataWidget?) ...[
          const SizedBox(height: 12),
          metadataWidget,
        ],
      ],
    );
  }

  Widget? _metadataWidget() {
    final metadata = _latestStreamConfig?.metadata ?? _baselineConfig?.metadata;
    if (metadata == null) return null;
    final by = metadata.updatedByEmail.trim().isEmpty
        ? 'غير معروف'
        : metadata.updatedByEmail.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.history, size: 17, color: AppTheme.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'آخر تعديل: ${_formatMetadataDate(metadata)} بواسطة $by',
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ),
      ],
    );
  }

  String _streamErrorText(AsyncValue<AppConfigModel?> configAsync) {
    final error = configAsync.asError?.error;
    if (error == null) {
      return 'تعذّر الاتصال بخادم الإعدادات، يرجى المحاولة مرة أخرى.';
    }
    return AppException.friendly(error);
  }

  String _formatMetadataDate(ConfigMetadata metadata) {
    try {
      return metadata.formatUpdatedAt('ar');
    } catch (_) {
      final value = metadata.updatedAt?.toLocal();
      if (value == null) {
        return 'غير متوفر';
      }
      String two(int number) => number.toString().padLeft(2, '0');
      return '${value.year}/${two(value.month)}/${two(value.day)} '
          '${two(value.hour)}:${two(value.minute)}';
    }
  }

  List<Widget> _buildBody({
    required AsyncValue<AppConfigModel?> configAsync,
    required bool canWrite,
    required bool readOnly,
  }) {
    if (!_formInitialized) {
      if (configAsync.isLoading && !configAsync.hasValue) {
        return const [
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 56, horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'جاري تحميل الإعدادات...',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ];
      }

      final hasError = configAsync.hasError;
      if (hasError && !configAsync.hasValue) {
        return [
          EmptyState(
            icon: Icons.error_outline,
            title: 'تعذّر تحميل الإعدادات',
            message: _streamErrorText(configAsync),
            action: OutlinedButton.icon(
              onPressed: canWrite && !readOnly
                  ? () => ref.invalidate(appConfigStreamProvider)
                  : null,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ),
        ];
      }

      return [
        EmptyState(
          icon: Icons.inbox_outlined,
          title: 'لا توجد إعدادات محفوظة بعد',
          message: 'لم يُعثر على مستند إعدادات في قاعدة البيانات. يمكنك بدء نموذج فارغ وملء القيم المطلوبة ثم حفظها.',
          action: FilledButton.icon(
            key: const ValueKey<String>('start_empty_config_button'),
            onPressed: canWrite && !readOnly ? _startEmptyDraft : null,
            icon: const Icon(Icons.add),
            label: const Text('بدء نموذج إعدادات فارغة'),
          ),
        ),
      ];
    }

    return [
      const InfoBanner(
        text: 'لا تُحفظ التعديلات تلقائياً أثناء الكتابة؛ راجع القيم ثم اضغط «حفظ التعديلات» لتطبيقها.',
        tone: 'info',
      ),
      _AdaptivePair(
        first: _buildApiSection(readOnly),
        second: _buildAppModeSection(readOnly),
      ),
      const SizedBox(height: 16),
      _buildPlatformSection(readOnly),
      const SizedBox(height: 16),
      _AdaptivePair(
        first: _buildFeaturesSection(readOnly),
        second: _buildIntegrationsSection(readOnly),
      ),
      const SizedBox(height: 16),
      _AdaptivePair(
        first: _buildMessagesSection(readOnly),
        second: _buildVersionSection(readOnly),
      ),
      const SizedBox(height: 16),
      if (_validationErrors.isNotEmpty)
        InfoBanner(text: _validationErrors.join('\n'), tone: 'error'),
      _buildSaveBar(canWrite: canWrite, readOnly: readOnly),
    ];
  }

  Widget _buildApiSection(bool readOnly) {
    return SectionCard(
      title: 'إعدادات الاتصال والخوادم',
      subtitle: 'روابط الخوادم وروابط الصور لبيئتي التشغيل والاختبار.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _spacedChildren([
          _configField(
            fieldKey: 'base_url',
            controller: _controllers.baseUrl,
            label: 'الرابط الأساسي للخادم',
            hint: 'https://...',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'base_url_test',
            controller: _controllers.baseUrlTest,
            label: 'رابط الخادم للاختبار',
            hint: 'https://...',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'image_base_url',
            controller: _controllers.imageBaseUrl,
            label: 'الرابط الأساسي للصور',
            hint: 'https://...',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'image_base_url_test',
            controller: _controllers.imageBaseUrlTest,
            label: 'رابط الصور للاختبار',
            hint: 'https://...',
            readOnly: readOnly,
          ),
        ]),
      ),
    );
  }

  Widget _buildAppModeSection(bool readOnly) {
    return SectionCard(
      title: 'وضع التطبيق',
      subtitle: 'خيارات التشغيل العامة التي تؤثر في جميع المنصات.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _switchTile(
            keyName: 'app_force_update',
            title: 'التحديث الإجباري',
            subtitle: 'إلزام المستخدمين بتحديث التطبيق إلى أحدث إصدار.',
            value: _appForceUpdate,
            readOnly: readOnly,
            onChanged: (value) => _appForceUpdate = value,
          ),
          _switchTile(
            keyName: 'app_is_dev',
            title: 'وضع التطوير',
            subtitle: 'تشغيل التطبيق بإعدادات وواجهات بيئة التطوير.',
            value: _appIsDev,
            readOnly: readOnly,
            onChanged: (value) => _appIsDev = value,
          ),
          _switchTile(
            keyName: 'app_is_maintenance',
            title: 'وضع الصيانة',
            subtitle: 'إيقاف وصول المستخدمين مؤقتاً مع عرض رسالة الصيانة.',
            value: _appIsMaintenance,
            readOnly: readOnly,
            onChanged: (value) => _appIsMaintenance = value,
          ),
          _switchTile(
            keyName: 'app_show_dialog',
            title: 'إظهار نافذة الحوار',
            subtitle: 'عرض النافذة التعريفية المخصصة داخل التطبيق.',
            value: _appShowDialog,
            readOnly: readOnly,
            onChanged: (value) => _appShowDialog = value,
          ),
          const Divider(height: 12),
          const Text(
            'تفعيل الصيانة أو التحديث الإجباري من حالة الإيقاف يتطلب تأكيداً قبل الحفظ.',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformSection(bool readOnly) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 4, bottom: 10),
          child: Text(
            'إعدادات المنصات',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        _AdaptivePair(
          first: _buildPlatformCard(
            readOnly: readOnly,
            keyPrefix: 'android',
            title: 'إعدادات أندرويد',
            subtitle: 'إعدادات التحديث والإصدار والمتجر لتطبيق أندرويد.',
            icon: Icons.phone_android,
            forceUpdate: _androidForceUpdate,
            onForceUpdate: (value) => _androidForceUpdate = value,
            showDialog: _androidShowDialog,
            onShowDialog: (value) => _androidShowDialog = value,
            latestVersionController: _controllers.androidLatestVersion,
            minVersionController: _controllers.androidMinVersion,
            storeUrlController: _controllers.androidStoreUrl,
          ),
          second: _buildPlatformCard(
            readOnly: readOnly,
            keyPrefix: 'ios',
            title: 'إعدادات iOS',
            subtitle: 'إعدادات التحديث والإصدار والمتجر لتطبيق iOS.',
            icon: Icons.phone_iphone,
            forceUpdate: _iosForceUpdate,
            onForceUpdate: (value) => _iosForceUpdate = value,
            showDialog: _iosShowDialog,
            onShowDialog: (value) => _iosShowDialog = value,
            latestVersionController: _controllers.iosLatestVersion,
            minVersionController: _controllers.iosMinVersion,
            storeUrlController: _controllers.iosStoreUrl,
          ),
        ),
      ],
    );
  }

  Widget _buildPlatformCard({
    required bool readOnly,
    required String keyPrefix,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool forceUpdate,
    required ValueChanged<bool> onForceUpdate,
    required bool showDialog,
    required ValueChanged<bool> onShowDialog,
    required TextEditingController latestVersionController,
    required TextEditingController minVersionController,
    required TextEditingController storeUrlController,
  }) {
    return SectionCard(
      title: title,
      subtitle: subtitle,
      trailing: Icon(icon, color: AppTheme.primary, size: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _switchTile(
            keyName: '${keyPrefix}_force_update',
            title: 'التحديث الإجباري',
            value: forceUpdate,
            readOnly: readOnly,
            onChanged: onForceUpdate,
          ),
          _switchTile(
            keyName: '${keyPrefix}_show_dialog',
            title: 'إظهار نافذة الحوار',
            value: showDialog,
            readOnly: readOnly,
            onChanged: onShowDialog,
          ),
          const SizedBox(height: 8),
          _configField(
            fieldKey: '${keyPrefix}_latest_version',
            controller: latestVersionController,
            label: 'أحدث إصدار',
            hint: '1.0.0',
            readOnly: readOnly,
            ltr: true,
          ),
          const SizedBox(height: 14),
          _configField(
            fieldKey: '${keyPrefix}_min_supported_version',
            controller: minVersionController,
            label: 'أدنى إصدار مدعوم',
            hint: '1.0.0',
            readOnly: readOnly,
            ltr: true,
          ),
          const SizedBox(height: 14),
          _configField(
            fieldKey: '${keyPrefix}_store_url',
            controller: storeUrlController,
            label: 'رابط المتجر',
            hint: 'https://...',
            readOnly: readOnly,
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection(bool readOnly) {
    final extraKeys =
        _features.keys
            .where((key) => key != 'enable_payment')
            .toList(growable: false)
          ..sort();

    return SectionCard(
      title: 'مفاتيح الميزات',
      subtitle: 'التحكم في تشغيل وإيقاف الميزات المتاحة في التطبيق.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InfoBanner(
            text: 'إضافة مفتاح ميزة هنا لا تُنشئ شاشة أو واجهة جديدة في تطبيق الجوال؛ يجب أن يدعم التطبيق هذه الميزة برمجياً أولاً.',
            tone: 'info',
          ),
          _switchTile(
            keyName: 'feature_enable_payment',
            title: 'تفعيل الدفع الإلكتروني',
            subtitle: 'المفتاح الأساسي لتفعيل الدفع داخل التطبيق.',
            value: _features['enable_payment'] ?? false,
            readOnly: readOnly,
            onChanged: (value) => _features['enable_payment'] = value,
          ),
          const Divider(height: 20),
          const Text(
            'مفاتيح الميزات الإضافية',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (extraKeys.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'لا توجد مفاتيح إضافية حالياً.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            )
          else
            ..._spacedChildren([
              for (final featureKey in extraKeys)
                _buildExtraFeatureRow(
                  featureKey: featureKey,
                  value: _features[featureKey] ?? false,
                  readOnly: readOnly,
                ),
            ], 6),
          const Divider(height: 24),
          _configField(
            fieldKey: 'new_feature_key',
            controller: _newFeatureKeyController,
            label: 'مفتاح الميزة الجديد',
            helperText: _featureKeyError == null
                ? 'أحرف إنجليزية صغيرة وشرطة سفلية (_) فقط.'
                : null,
            errorText: _featureKeyError,
            readOnly: readOnly,
            onChanged: _onFeatureKeyChanged,
          ),
          const SizedBox(height: 6),
          _switchTile(
            keyName: 'new_feature_enabled',
            title: 'تفعيل المفتاح الجديد عند إضافته',
            value: _newFeatureEnabled,
            readOnly: readOnly,
            onChanged: (value) => _newFeatureEnabled = value,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey<String>('add_feature_button'),
              onPressed: readOnly ? null : _addFeature,
              icon: const Icon(Icons.add),
              label: const Text('إضافة الميزة'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtraFeatureRow({
    required String featureKey,
    required bool value,
    required bool readOnly,
  }) {
    return Row(
      children: [
        Expanded(
          child: SwitchListTile(
            key: ValueKey<String>('feature_$featureKey'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              featureKey,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.start,
            ),
            subtitle: Text(
              value ? 'الحالة: مفعّل' : 'الحالة: معطّل',
              style: TextStyle(
                fontSize: 12,
                color: value ? AppTheme.success : AppTheme.textSecondary,
              ),
            ),
            value: value,
            onChanged: readOnly
                ? null
                : (newValue) =>
                      _updateLocalState(() => _features[featureKey] = newValue),
          ),
        ),
        IconButton(
          key: ValueKey<String>('remove_feature_$featureKey'),
          tooltip: 'حذف المفتاح',
          onPressed: readOnly ? null : () => _removeFeature(featureKey),
          icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
        ),
      ],
    );
  }

  Widget _buildIntegrationsSection(bool readOnly) {
    return SectionCard(
      title: 'التكاملات والخدمات الخارجية',
      subtitle: 'إعدادات الخرائط وخدمة الاتصال اللحظي.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InfoBanner(
            text: 'مفاتيح العميل المستخدمة داخل التطبيق ليست أسرار خادم، لكن يجب إبقاء المفاتيح الحساسة في خادم خلفي آمن، ولا تسجّل قيم المفاتيح في السجلات أبداً.',
            tone: 'warn',
          ),
          _configField(
            fieldKey: 'maps_api_key',
            controller: _controllers.mapsApiKey,
            label: 'مفتاح الخرائط',
            readOnly: readOnly,
            obscureText: _obscureMapsApiKey,
            keyboardType: TextInputType.visiblePassword,
            suffixIcon: IconButton(
              tooltip: _obscureMapsApiKey ? 'إظهار المفتاح' : 'إخفاء المفتاح',
              onPressed: readOnly
                  ? null
                  : () => setState(
                      () => _obscureMapsApiKey = !_obscureMapsApiKey,
                    ),
              icon: Icon(
                _obscureMapsApiKey
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _configField(
            fieldKey: 'socket_url',
            controller: _controllers.socketUrl,
            label: 'رابط الاتصال اللحظي',
            hint: 'https://...',
            readOnly: readOnly,
          ),
          const SizedBox(height: 14),
          _configField(
            fieldKey: 'socket_url_test',
            controller: _controllers.socketUrlTest,
            label: 'رابط الاتصال اللحظي للاختبار',
            hint: 'https://...',
            readOnly: readOnly,
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesSection(bool readOnly) {
    return SectionCard(
      title: 'الرسائل والنصوص',
      subtitle: 'النصوص التي تظهر للمستخدمين في الحالات المختلفة.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _spacedChildren([
          _configField(
            fieldKey: 'force_update_message',
            controller: _controllers.forceUpdateMessage,
            label: 'رسالة التحديث الإجباري',
            helperText: 'مطلوبة عند تفعيل التحديث الإجباري.',
            readOnly: readOnly,
            ltr: false,
            minLines: 3,
            maxLines: null,
          ),
          _configField(
            fieldKey: 'maintenance_message',
            controller: _controllers.maintenanceMessage,
            label: 'رسالة الصيانة',
            helperText: 'مطلوبة عند تفعيل وضع الصيانة.',
            readOnly: readOnly,
            ltr: false,
            minLines: 3,
            maxLines: null,
          ),
          _configField(
            fieldKey: 'update_message',
            controller: _controllers.updateMessage,
            label: 'رسالة التحديث',
            readOnly: readOnly,
            ltr: false,
            minLines: 3,
            maxLines: null,
          ),
          _configField(
            fieldKey: 'welcome_message',
            controller: _controllers.welcomeMessage,
            label: 'رسالة الترحيب',
            readOnly: readOnly,
            ltr: false,
            minLines: 3,
            maxLines: null,
          ),
        ]),
      ),
    );
  }

  Widget _buildVersionSection(bool readOnly) {
    return SectionCard(
      title: 'الإصدارات وروابط المتاجر',
      subtitle: 'أرقام الإصدارات وروابط الصفحات الرسمية في المتاجر.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _spacedChildren([
          _configField(
            fieldKey: 'latest_version_android',
            controller: _controllers.latestVersionAndroid,
            label: 'أحدث إصدار لأندرويد',
            hint: '1.0.0',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'latest_version_ios',
            controller: _controllers.latestVersionIos,
            label: 'أحدث إصدار لـ iOS',
            hint: '1.0.0',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'min_supported_version_android',
            controller: _controllers.minVersionAndroid,
            label: 'أدنى إصدار مدعوم لأندرويد',
            hint: '1.0.0',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'min_supported_version_ios',
            controller: _controllers.minVersionIos,
            label: 'أدنى إصدار مدعوم لـ iOS',
            hint: '1.0.0',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'android_store_url',
            controller: _controllers.versionAndroidStoreUrl,
            label: 'رابط متجر أندرويد',
            hint: 'https://...',
            readOnly: readOnly,
          ),
          _configField(
            fieldKey: 'ios_store_url',
            controller: _controllers.versionIosStoreUrl,
            label: 'رابط متجر iOS',
            hint: 'https://...',
            readOnly: readOnly,
          ),
        ]),
      ),
    );
  }

  Widget _buildSaveBar({required bool canWrite, required bool readOnly}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  key: const ValueKey<String>('save_config_button'),
                  onPressed: canWrite && !readOnly && _formInitialized
                      ? _save
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isSaving) ...[
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Text('حفظ التعديلات'),
                    ],
                  ),
                ),
                OutlinedButton(
                  key: const ValueKey<String>('reset_config_button'),
                  onPressed: canWrite && !readOnly && _formInitialized
                      ? _resetForm
                      : null,
                  child: const Text('إلغاء / إعادة التعيين'),
                ),
              ],
            ),
            if (_isSaving) ...[
              const SizedBox(height: 12),
              const Text(
                'جاري حفظ الإعدادات في قاعدة البيانات، يرجى الانتظار...',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _configField({
    required String fieldKey,
    required TextEditingController controller,
    required String label,
    required bool readOnly,
    String? hint,
    String? helperText,
    String? errorText,
    bool ltr = true,
    bool obscureText = false,
    int? minLines,
    int? maxLines = 1,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) {
    final isMultiline = maxLines == null || maxLines > 1;
    return TextFormField(
      key: ValueKey<String>('field_$fieldKey'),
      controller: controller,
      enabled: !readOnly,
      obscureText: obscureText,
      minLines: minLines,
      maxLines: maxLines,
      keyboardType:
          keyboardType ??
          (isMultiline
              ? TextInputType.multiline
              : (ltr ? TextInputType.url : TextInputType.text)),
      textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
      textAlign: TextAlign.start,
      textCapitalization: TextCapitalization.none,
      autocorrect: !ltr && !obscureText,
      enableSuggestions: !ltr && !obscureText,
      onChanged: onChanged ?? (_) => _clearValidationErrors(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        helperMaxLines: 2,
        errorText: errorText,
        alignLabelWithHint: isMultiline,
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _switchTile({
    required String keyName,
    required String title,
    required bool value,
    required bool readOnly,
    required ValueChanged<bool> onChanged,
    String? subtitle,
  }) {
    return SwitchListTile(
      key: ValueKey<String>('switch_$keyName'),
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      value: value,
      onChanged: readOnly
          ? null
          : (newValue) => _updateLocalState(() => onChanged(newValue)),
    );
  }

  void _applyConfigToForm(AppConfigModel config) {
    _controllers.baseUrl.text = config.api.baseUrl;
    _controllers.baseUrlTest.text = config.api.baseUrlTest;
    _controllers.imageBaseUrl.text = config.api.imageBaseUrl;
    _controllers.imageBaseUrlTest.text = config.api.imageBaseUrlTest;

    _appForceUpdate = config.appMode.forceUpdate;
    _appIsDev = config.appMode.isDev;
    _appIsMaintenance = config.appMode.isMaintenance;
    _appShowDialog = config.appMode.showDialog;

    _androidForceUpdate = config.android.forceUpdate;
    _androidShowDialog = config.android.showDialog;
    _iosForceUpdate = config.ios.forceUpdate;
    _iosShowDialog = config.ios.showDialog;

    _controllers.androidLatestVersion.text = config.android.latestVersion;
    _controllers.androidMinVersion.text = config.android.minSupportedVersion;
    _controllers.androidStoreUrl.text = config.android.storeUrl;
    _controllers.iosLatestVersion.text = config.ios.latestVersion;
    _controllers.iosMinVersion.text = config.ios.minSupportedVersion;
    _controllers.iosStoreUrl.text = config.ios.storeUrl;

    _features = <String, bool>{
      'enable_payment': config.features['enable_payment'] ?? false,
      ...config.features,
    };

    _controllers.mapsApiKey.text = config.integrations.mapsApiKey;
    _controllers.socketUrl.text = config.integrations.socketUrl;
    _controllers.socketUrlTest.text = config.integrations.socketUrlTest;

    _controllers.forceUpdateMessage.text = config.messages.forceUpdateMessage;
    _controllers.maintenanceMessage.text = config.messages.maintenanceMessage;
    _controllers.updateMessage.text = config.messages.updateMessage;
    _controllers.welcomeMessage.text = config.messages.welcomeMessage;

    _controllers.latestVersionAndroid.text =
        config.version.latestVersionAndroid;
    _controllers.latestVersionIos.text = config.version.latestVersionIos;
    _controllers.minVersionAndroid.text =
        config.version.minSupportedVersionAndroid;
    _controllers.minVersionIos.text = config.version.minSupportedVersionIos;
    _controllers.versionAndroidStoreUrl.text = config.version.androidStoreUrl;
    _controllers.versionIosStoreUrl.text = config.version.iosStoreUrl;

    _newFeatureKeyController.clear();
    _newFeatureEnabled = false;
    _featureKeyError = null;
    _obscureMapsApiKey = true;
    _validationErrors = const <String>[];
  }

  void _updateLocalState(VoidCallback update) {
    if (_isProcessing) return;
    setState(() {
      update();
      _validationErrors = const <String>[];
    });
  }

  void _clearValidationErrors() {
    if (_validationErrors.isEmpty) return;
    setState(() => _validationErrors = const <String>[]);
  }

  void _onFeatureKeyChanged(String _) {
    if (_featureKeyError == null && _validationErrors.isEmpty) return;
    setState(() {
      _featureKeyError = null;
      _validationErrors = const <String>[];
    });
  }

  void _startEmptyDraft() {
    final admin = ref.read(adminAccessProvider).value;
    if (admin == null || !admin.canWrite || _isProcessing) return;
    setState(() {
      final empty = AppConfigModel.empty();
      _applyConfigToForm(empty);
      _baselineConfig = empty;
      _formInitialized = true;
      _isEmptyDraft = true;
    });
  }

  void _resetForm() {
    final admin = ref.read(adminAccessProvider).value;
    if (admin == null ||
        !admin.canWrite ||
        _isProcessing ||
        !_formInitialized) {
      return;
    }
    final target =
        _latestStreamConfig ?? _baselineConfig ?? AppConfigModel.empty();
    setState(() {
      _applyConfigToForm(target);
      _baselineConfig = target;
      if (_latestStreamConfig != null) _isEmptyDraft = false;
    });
    _showSnackBar('تمت إعادة التعديلات غير المحفوظة إلى آخر نسخة متاحة.');
  }

  void _addFeature() {
    final admin = ref.read(adminAccessProvider).value;
    if (admin == null || !admin.canWrite || _isProcessing) return;

    final key = _newFeatureKeyController.text.trim();
    String? error;
    if (key.isEmpty) {
      error = 'يرجى إدخال مفتاح الميزة أولاً.';
    } else if (!_featureKeyPattern.hasMatch(key)) {
      error = 'يجب أن يتكون المفتاح من أحرف إنجليزية صغيرة وشرطة سفلية فقط.';
    } else if (_features.containsKey(key)) {
      error = 'هذا المفتاح موجود بالفعل ولا يمكن تكراره.';
    }

    if (error != null) {
      setState(() => _featureKeyError = error);
      return;
    }

    setState(() {
      _features[key] = _newFeatureEnabled;
      _featureKeyError = null;
      _newFeatureKeyController.clear();
      _newFeatureEnabled = false;
    });
  }

  void _removeFeature(String key) {
    if (key == 'enable_payment') return;
    _updateLocalState(() => _features.remove(key));
  }

  AppConfigModel _buildModelFromForm() {
    final source = _latestStreamConfig ?? _baselineConfig;
    final features = Map<String, bool>.from(_features)
      ..putIfAbsent('enable_payment', () => false);

    return AppConfigModel(
      api: ApiConfig(
        baseUrl: _controllers.baseUrl.text.trim(),
        baseUrlTest: _controllers.baseUrlTest.text.trim(),
        imageBaseUrl: _controllers.imageBaseUrl.text.trim(),
        imageBaseUrlTest: _controllers.imageBaseUrlTest.text.trim(),
      ),
      appMode: AppModeConfig(
        forceUpdate: _appForceUpdate,
        isDev: _appIsDev,
        isMaintenance: _appIsMaintenance,
        showDialog: _appShowDialog,
      ),
      android: PlatformConfig(
        forceUpdate: _androidForceUpdate,
        showDialog: _androidShowDialog,
        latestVersion: _controllers.androidLatestVersion.text.trim(),
        minSupportedVersion: _controllers.androidMinVersion.text.trim(),
        storeUrl: _controllers.androidStoreUrl.text.trim(),
      ),
      ios: PlatformConfig(
        forceUpdate: _iosForceUpdate,
        showDialog: _iosShowDialog,
        latestVersion: _controllers.iosLatestVersion.text.trim(),
        minSupportedVersion: _controllers.iosMinVersion.text.trim(),
        storeUrl: _controllers.iosStoreUrl.text.trim(),
      ),
      features: features,
      integrations: IntegrationsConfig(
        mapsApiKey: _controllers.mapsApiKey.text.trim(),
        socketUrl: _controllers.socketUrl.text.trim(),
        socketUrlTest: _controllers.socketUrlTest.text.trim(),
      ),
      messages: MessagesConfig(
        forceUpdateMessage: _controllers.forceUpdateMessage.text.trim(),
        maintenanceMessage: _controllers.maintenanceMessage.text.trim(),
        updateMessage: _controllers.updateMessage.text.trim(),
        welcomeMessage: _controllers.welcomeMessage.text.trim(),
      ),
      version: VersionConfig(
        latestVersionAndroid: _controllers.latestVersionAndroid.text.trim(),
        latestVersionIos: _controllers.latestVersionIos.text.trim(),
        minSupportedVersionAndroid: _controllers.minVersionAndroid.text.trim(),
        minSupportedVersionIos: _controllers.minVersionIos.text.trim(),
        androidStoreUrl: _controllers.versionAndroidStoreUrl.text.trim(),
        iosStoreUrl: _controllers.versionIosStoreUrl.text.trim(),
      ),
      metadata: source?.metadata,
      unknownTopLevelKeys: Map<String, dynamic>.from(
        source?.unknownTopLevelKeys ?? const <String, dynamic>{},
      ),
    );
  }

  Future<void> _save() async {
    if (_isProcessing || !_formInitialized) return;

    final admin = ref.read(adminAccessProvider).value;
    if (admin == null || !admin.canWrite) {
      _showSnackBar('لا تملك صلاحية حفظ الإعدادات.', isError: true);
      return;
    }

    // بناء النموذج الجديد يتم فقط عند طلب الحفظ.
    final next = _buildModelFromForm();
    final errors = next.validate();
    if (errors.isNotEmpty) {
      setState(() {
        _validationErrors = List<String>.unmodifiable(errors);
      });
      _showSnackBar(
        'يرجى مراجعة أخطاء الحقول الموضحة أسفل النموذج.',
        isError: true,
      );
      return;
    }

    final previous =
        _baselineConfig ?? _latestStreamConfig ?? AppConfigModel.empty();
    final maintenanceTurningOn =
        next.appMode.isMaintenance && !previous.appMode.isMaintenance;
    final forceUpdateTurningOn =
        next.appMode.forceUpdate && !previous.appMode.forceUpdate;

    setState(() {
      _isProcessing = true;
      _validationErrors = const <String>[];
    });

    try {
      if (maintenanceTurningOn || forceUpdateTurningOn) {
        if (!mounted) return;
        final confirmed = await ConfirmDialog.confirm(
          context: context,
          title: _confirmationTitle(maintenanceTurningOn, forceUpdateTurningOn),
          message: _confirmationMessage(
            maintenanceTurningOn,
            forceUpdateTurningOn,
          ),
          confirmLabel: 'تأكيد الحفظ',
          danger: true,
        );
        if (!mounted || !confirmed) return;
      }

      if (!mounted) return;
      setState(() => _isSaving = true);

      await ref
          .read(appConfigRepositoryProvider)
          .saveConfig(previous: previous, next: next, admin: admin);

      if (!mounted) return;
      setState(() {
        _baselineConfig = next;
        _isEmptyDraft = false;
      });
      _showSnackBar('تم حفظ الإعدادات بنجاح.');
    } catch (error) {
      _showSnackBar(AppException.friendly(error), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isSaving = false;
        });
      }
    }
  }

  String _confirmationTitle(bool maintenance, bool forceUpdate) {
    if (maintenance && forceUpdate) {
      return 'تأكيد تفعيل الصيانة والتحديث الإجباري';
    }
    if (maintenance) return 'تأكيد تفعيل وضع الصيانة';
    return 'تأكيد تفعيل التحديث الإجباري';
  }

  String _confirmationMessage(bool maintenance, bool forceUpdate) {
    if (maintenance && forceUpdate) {
      return 'أنت على وشك تفعيل وضع الصيانة والتحديث الإجباري معاً، مما سيؤثر مباشرة في وصول المستخدمين إلى التطبيق. هل تريد المتابعة؟';
    }
    if (maintenance) {
      return 'عند الحفظ سيدخل التطبيق في وضع الصيانة ولن يتمكن المستخدمون من استخدامه بشكل طبيعي حتى إيقاف هذا الوضع. هل تريد المتابعة؟';
    }
    return 'عند الحفظ سيُطلب من المستخدمين تحديث التطبيق بشكل إجباري وفق الإعدادات الحالية. هل تريد المتابعة؟';
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppTheme.danger : null,
        ),
      );
  }
}

class _ConfigTextControllers {
  final TextEditingController baseUrl = TextEditingController();
  final TextEditingController baseUrlTest = TextEditingController();
  final TextEditingController imageBaseUrl = TextEditingController();
  final TextEditingController imageBaseUrlTest = TextEditingController();

  final TextEditingController androidLatestVersion = TextEditingController();
  final TextEditingController androidMinVersion = TextEditingController();
  final TextEditingController androidStoreUrl = TextEditingController();
  final TextEditingController iosLatestVersion = TextEditingController();
  final TextEditingController iosMinVersion = TextEditingController();
  final TextEditingController iosStoreUrl = TextEditingController();

  final TextEditingController mapsApiKey = TextEditingController();
  final TextEditingController socketUrl = TextEditingController();
  final TextEditingController socketUrlTest = TextEditingController();

  final TextEditingController forceUpdateMessage = TextEditingController();
  final TextEditingController maintenanceMessage = TextEditingController();
  final TextEditingController updateMessage = TextEditingController();
  final TextEditingController welcomeMessage = TextEditingController();

  final TextEditingController latestVersionAndroid = TextEditingController();
  final TextEditingController latestVersionIos = TextEditingController();
  final TextEditingController minVersionAndroid = TextEditingController();
  final TextEditingController minVersionIos = TextEditingController();
  final TextEditingController versionAndroidStoreUrl = TextEditingController();
  final TextEditingController versionIosStoreUrl = TextEditingController();

  void dispose() {
    baseUrl.dispose();
    baseUrlTest.dispose();
    imageBaseUrl.dispose();
    imageBaseUrlTest.dispose();
    androidLatestVersion.dispose();
    androidMinVersion.dispose();
    androidStoreUrl.dispose();
    iosLatestVersion.dispose();
    iosMinVersion.dispose();
    iosStoreUrl.dispose();
    mapsApiKey.dispose();
    socketUrl.dispose();
    socketUrlTest.dispose();
    forceUpdateMessage.dispose();
    maintenanceMessage.dispose();
    updateMessage.dispose();
    welcomeMessage.dispose();
    latestVersionAndroid.dispose();
    latestVersionIos.dispose();
    minVersionAndroid.dispose();
    minVersionIos.dispose();
    versionAndroidStoreUrl.dispose();
    versionIosStoreUrl.dispose();
  }
}

/// عمودان على الشاشات الواسعة وعمود واحد على الشاشات الضيقة.
class _AdaptivePair extends StatelessWidget {
  const _AdaptivePair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1024) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 16),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 16), second],
        );
      },
    );
  }
}

List<Widget> _spacedChildren(List<Widget> children, [double spacing = 14]) {
  final result = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    if (i > 0) result.add(SizedBox(height: spacing));
    result.add(children[i]);
  }
  return result;
}
