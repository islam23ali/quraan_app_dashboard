import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/dashboard_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dashboard_toast.dart';
import '../../auth/data/admin_repository.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_models.dart';

/// إنشاء مسودات الإشعارات ومعاينتها وعرض سجلها الحقيقي.
/// الإرسال الفعلي لا يتم إلا عبر Cloud Function آمنة عند تفعيلها.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _imageUrlController = TextEditingController();

  String _targetAudience = 'all_users'; // Topic المسموح فقط
  String _platform = 'all';
  String _type = 'general';
  String _actionType = 'none'; // 'none' | 'navigate'
  String _actionValue =
      ''; // مفتاح من DashboardConfig.notificationNavigationKeys
  bool _savingDraft = false;
  bool _sending = false;

  static final Map<String, String> _audiences = <String, String>{
    for (final topic in DashboardConfig.defaultTopics)
      topic: _audienceLabel(topic),
  };

  static const Map<String, String> _platforms = <String, String>{
    'all': 'كل المنصات',
    'android': 'أندرويد',
    'ios': 'iOS',
  };

  static const Map<String, String> _types = <String, String>{
    'general': 'عام',
    'announcement': 'إعلان',
    'reminder': 'تذكير',
    'alert': 'تنبيه',
  };

  static const Map<String, String> _actionTypes = <String, String>{
    'none': 'بدون إجراء',
    'navigate': 'فتح شاشة في التطبيق (navigate)',
  };

  static String _audienceLabel(String topic) => switch (topic) {
    'all_users' => 'جميع المستخدمين (all_users)',
    'android_users' => 'مستخدمو أندرويد (android_users)',
    'ios_users' => 'مستخدمو iOS (ios_users)',
    _ => topic,
  };

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _onActionTypeChanged(String value) {
    setState(() {
      _actionType = value;
      _actionValue = value == 'navigate'
          ? DashboardConfig.notificationNavigationKeys.first
          : '';
    });
  }

  NotificationDraft _buildDraft() => NotificationDraft(
    title: _titleController.text.trim(),
    body: _bodyController.text.trim(),
    targetAudience: _targetAudience,
    platform: _platform,
    topic: _targetAudience,
    imageUrl: _imageUrlController.text.trim(),
    type: _type,
    actionType: _actionType,
    actionValue: _actionType == 'navigate' ? _actionValue.trim() : '',
    // الجدولة غير مفعّلة حالياً؛ لا يُضبط scheduledAt.
  );

  void _notify(String message) {
    if (!mounted) return;
    DashboardToast.show(context, message);
  }

  Future<void> _saveDraft(AdminAccess admin) async {
    final draft = _buildDraft();
    final errors = draft.validate();
    if (errors.isNotEmpty) {
      _notify(errors.join('\n'));
      return;
    }
    setState(() => _savingDraft = true);
    try {
      await ref.read(notificationsRepositoryProvider).saveDraft(draft, admin);
      _notify('تم حفظ المسودة في Firebase');
    } catch (e) {
      _notify(AppException.friendly(e));
    } finally {
      if (mounted) setState(() => _savingDraft = false);
    }
  }

  Future<void> _send(AdminAccess admin) async {
    final repository = ref.read(notificationsRepositoryProvider);
    if (!repository.canSend || !admin.canWrite) return;

    final draft = _buildDraft();
    final errors = draft.validate();
    if (errors.isNotEmpty) {
      _notify(errors.join('\n'));
      return;
    }
    final actionSummary = draft.actionType == 'navigate'
        ? 'فتح شاشة «${DashboardConfig.notificationNavigationLabels[draft.actionValue] ?? draft.actionValue}» (${draft.actionValue})'
        : 'بدون إجراء تنقل';
    if (!mounted) return;
    final confirmed = await ConfirmDialog.confirm(
      context: context,
      title: 'تأكيد الإرسال العام',
      message:
          'سيُرسل هذا الإشعار إلى جميع المشتركين في الموضوع '
          '«${_audienceLabel(draft.topic)}».\n'
          'الإجراء عند الضغط: $actionSummary.\n'
          'هل تريد المتابعة؟',
      confirmLabel: 'تأكيد الإرسال',
      danger: true,
    );
    if (!mounted || !confirmed) return;

    setState(() => _sending = true);
    try {
      await repository.send(draft: draft, admin: admin);
      _notify('تم تأكيد الإرسال من الخادم');
    } catch (e) {
      _notify(AppException.friendly(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminAsync = ref.watch(adminAccessProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AsyncStateView<AdminAccess>(
        asyncValue: adminAsync,
        builder: (admin) => _buildBody(context, admin),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AdminAccess admin) {
    final canWrite = admin.canWrite;
    final canSend = ref.watch(notificationsRepositoryProvider).canSend;
    final historyAsync = ref.watch(notificationsHistoryProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 700 ? 12 : 24,
        vertical: 20,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DashboardPageHeader(
                title: 'الإشعارات',
                eyebrow: 'الرسائل والموضوعات',
                subtitle: 'إنشاء وإرسال إشعارات FCM بالموضوعات مع معاينة وسجل الإرسال',
                icon: Icons.notifications_none_rounded,
              ),
              const SizedBox(height: 14),
              const InfoBanner(
                text:
                    'الإرسال يتم عبر مواضيع FCM فقط (all_users / android_users / ios_users)، '
                    'ويجب أن يشترك تطبيق الموبايل في الموضوع المستهدف. '
                    'لا يُرسل FCM مباشرة من المتصفح.',
              ),
              if (!canWrite)
                const InfoBanner(
                  text: 'لا تملك صلاحية إنشاء أو إرسال الإشعارات؛ النموذج للعرض فقط.',
                  tone: 'warn',
                ),
              if (!canSend)
                const InfoBanner(
                  tone: 'error',
                  text: 'يلزم إعداد Cloud Function آمنة أولاً؛ لا يُرسل FCM مباشرة من المتصفح',
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 860;
                  final form = _buildFormCard(admin, canWrite, canSend);
                  final preview = _buildPreviewCard();
                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [form, const SizedBox(height: 16), preview],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: form),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: preview),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'سجل الإشعارات',
                subtitle: 'المسودات ونتائج الإرسال المسجّلة في Firebase',
                child: AsyncStateView<List<NotificationDraft>>(
                  asyncValue: historyAsync,
                  emptyBuilder: const EmptyState(
                    icon: Icons.notifications_none,
                    title: 'لا يوجد سجل إشعارات',
                    message: 'ستظهر المسودات وحالات الإرسال هنا بعد حفظها أو إرسالها فعلياً.',
                  ),
                  builder: (history) => Column(
                    children: [
                      for (var i = 0; i < history.length; i++) ...[
                        _HistoryTile(item: history[i]),
                        if (i < history.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(AdminAccess admin, bool canWrite, bool canSend) {
    final enabled = canWrite && !_savingDraft && !_sending;
    return SectionCard(
      title: 'إنشاء إشعار',
      subtitle: 'يُحفظ كمسودة أو يُرسل عبر الخادم الآمن',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _titleController,
            enabled: enabled,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(labelText: 'عنوان الإشعار *'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bodyController,
            enabled: enabled,
            textDirection: TextDirection.rtl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'نص الإشعار *'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'الجمهور المستهدف (FCM Topic)',
            value: _targetAudience,
            options: _audiences,
            enabled: enabled,
            onChanged: (value) => setState(() => _targetAudience = value),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'المنصة',
            value: _platform,
            options: _platforms,
            enabled: enabled,
            onChanged: (value) => setState(() => _platform = value),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _imageUrlController,
            enabled: enabled,
            decoration: const InputDecoration(
              labelText: 'رابط صورة (اختياري)',
              helperText: 'https:// فقط',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'نوع الإشعار',
            value: _type,
            options: _types,
            enabled: enabled,
            onChanged: (value) => setState(() => _type = value),
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            label: 'نوع الإجراء (Action Type)',
            value: _actionType,
            options: _actionTypes,
            enabled: enabled,
            onChanged: _onActionTypeChanged,
          ),
          if (_actionType == 'navigate') ...[
            const SizedBox(height: 12),
            _buildDropdown(
              label: 'الشاشة المستهدفة عند الضغط',
              value: _actionValue,
              options: DashboardConfig.notificationNavigationLabels,
              enabled: enabled,
              onChanged: (value) => setState(() => _actionValue = value),
            ),
            const SizedBox(height: 6),
            const Text(
              'يُرسل التطبيق عند الضغط data: {"action_type": "navigate", "action_value": "<المفتاح>"} '
              'ويتولى التنقل بنفسه.',
              style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: canWrite && !_savingDraft && !_sending
                    ? () => _saveDraft(admin)
                    : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(_savingDraft ? 'جارٍ الحفظ...' : 'حفظ كمسودة'),
              ),
              FilledButton.icon(
                onPressed: canWrite && canSend && !_savingDraft && !_sending
                    ? () => _send(admin)
                    : null,
                icon: const Icon(Icons.send_outlined, size: 18),
                label: Text(_sending ? 'جارٍ الإرسال...' : 'إرسال'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required Map<String, String> options,
    required bool enabled,
    required ValueChanged<String> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        items: [
          for (final entry in options.entries)
            DropdownMenuItem<String>(
              value: entry.key,
              child: Text(
                entry.value,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
        ],
        onChanged: enabled
            ? (selected) {
                if (selected != null) onChanged(selected);
              }
            : null,
      ),
    );
  }

  Widget _buildPreviewCard() {
    final draft = _buildDraft();
    final title = draft.title;
    final body = draft.body;
    final imageUrl = draft.imageUrl;
    final uri = imageUrl.isEmpty ? null : Uri.tryParse(imageUrl);
    final showImage =
        uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    final actionLabel = draft.actionType == 'navigate'
        ? '${DashboardConfig.notificationNavigationLabels[draft.actionValue] ?? draft.actionValue} (${draft.actionValue})'
        : 'بدون إجراء';

    return SectionCard(
      title: 'معاينة الإشعار',
      subtitle: 'معاينة مباشرة لما يُحفظ أو يُرسل',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFCFB),
          border: Border.all(color: AppTheme.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'معاينة على جهاز المستخدم',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (showImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  height: 130,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 80,
                    alignment: Alignment.center,
                    color: AppTheme.primarySoft,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              title.isEmpty ? 'بدون عنوان' : title,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body.isEmpty ? 'بدون نص' : body,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusBadge(label: 'الموضوع: ${draft.topic}', status: 'info'),
                StatusBadge(
                  label: 'الجمهور: ${_audienceLabel(draft.targetAudience)}',
                  status: 'info',
                ),
                StatusBadge(
                  label:
                      'المنصة: ${_platforms[draft.platform] ?? draft.platform}',
                  status: 'info',
                ),
                StatusBadge(
                  label: 'الإجراء: $actionLabel',
                  status: draft.actionType == 'navigate' ? 'ok' : 'off',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});

  final NotificationDraft item;

  static String _statusTone(NotificationStatus status) => switch (status) {
    NotificationStatus.draft => 'info',
    NotificationStatus.scheduled => 'warn',
    NotificationStatus.sent => 'ok',
    NotificationStatus.failed => 'error',
  };

  String _formatDate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}/${two(date.month)}/${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFCFB),
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title.isEmpty ? 'إشعار بلا عنوان' : item.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: item.status.label,
                status: _statusTone(item.status),
              ),
            ],
          ),
          if (item.body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.body,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge(label: 'الموضوع: ${item.topic}', status: 'info'),
              StatusBadge(label: 'المنصة: ${item.platform}', status: 'info'),
              StatusBadge(label: 'النوع: ${item.type}', status: 'info'),
              if (item.actionType == 'navigate')
                StatusBadge(label: 'التنقل: ${item.actionValue}', status: 'ok'),
              if (item.createdAt != null)
                StatusBadge(
                  label: 'أُنشئ: ${_formatDate(item.createdAt!.toLocal())}',
                  status: 'off',
                ),
              if (item.scheduledAt != null)
                StatusBadge(
                  label: 'مجدول: ${_formatDate(item.scheduledAt!.toLocal())}',
                  status: 'warn',
                ),
            ],
          ),
          if (item.failureReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            InfoBanner(tone: 'error', text: 'سبب الفشل: ${item.failureReason}'),
          ],
        ],
      ),
    );
  }
}
