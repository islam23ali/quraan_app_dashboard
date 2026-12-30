import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dashboard_toast.dart';
import '../../auth/data/admin_repository.dart';
import '../data/features_repository.dart';
import '../domain/feature_item_model.dart';

/// إدارة أقسام/ميزات التطبيق: الإظهار، التفعيل، الترتيب، الإضافة والحذف.
class FeaturesScreen extends ConsumerWidget {
  const FeaturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAsync = ref.watch(adminAccessProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AsyncStateView<AdminAccess>(
        asyncValue: adminAsync,
        builder: (admin) => _FeaturesBody(admin: admin),
      ),
    );
  }
}

class _FeaturesBody extends ConsumerWidget {
  const _FeaturesBody({required this.admin});

  final AdminAccess admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canWrite = admin.canWrite;
    final featuresAsync = ref.watch(featuresStreamProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width < 700 ? 12 : 24,
        vertical: 20,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DashboardPageHeader(
                title: 'إدارة الأقسام',
                eyebrow: 'ميزات التطبيق',
                subtitle:
                    'تحكّم بظهور الأقسام وتفعيلها وترتيبها مباشرة من Firebase',
                icon: Icons.view_list_outlined,
              ),
              const SizedBox(height: 14),
              const InfoBanner(
                text:
                    'الفرق بين «ظاهر للمستخدم» (is_visible) و«يعمل عند الاستخدام» (is_enabled): '
                    'إخفاء القسم يزيله من القائمة، أما تعطيله فيُبقيه مرئياً لكنه لا يعمل عند فتحه.',
              ),
              if (!canWrite)
                const InfoBanner(
                  text: 'لا تملك صلاحية تعديل الأقسام؛ جميع عمليات الإضافة والتعديل والترتيب والحذف معطّلة.',
                  tone: 'warn',
                ),
              SectionCard(
                title: 'أقسام التطبيق',
                subtitle: 'تُقرأ القائمة مباشرة من إعدادات Firebase',
                trailing: FilledButton.icon(
                  onPressed: canWrite
                      ? () => _showAddFeatureDialog(context, ref, admin)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('إضافة قسم'),
                ),
                child: AsyncStateView<List<FeatureItem>>(
                  asyncValue: featuresAsync,
                  emptyBuilder: EmptyState(
                    icon: Icons.widgets_outlined,
                    title: 'لا توجد أقسام بعد',
                    message:
                        'ستظهر الأقسام هنا بمجرد إضافتها في إعدادات Firebase، '
                        'ولن يُفترض أي اسم قسم مسبقاً.',
                    action: canWrite
                        ? FilledButton.icon(
                            onPressed: () =>
                                _showAddFeatureDialog(context, ref, admin),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('إضافة قسم'),
                          )
                        : null,
                  ),
                  builder: (items) => Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        _FeatureRow(
                          item: items[i],
                          index: i,
                          total: items.length,
                          canWrite: canWrite,
                          onToggleVisible: (value) => _toggleVisible(
                            context,
                            ref,
                            admin,
                            items[i],
                            value,
                          ),
                          onToggleEnabled: (value) => _toggleEnabled(
                            context,
                            ref,
                            admin,
                            items[i],
                            value,
                          ),
                          onMove: (newIndex) =>
                              _reorder(context, ref, admin, items, i, newIndex),
                          onDelete: () =>
                              _delete(context, ref, admin, items[i]),
                        ),
                        if (i < items.length - 1) const SizedBox(height: 10),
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

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (!context.mounted) return;
      DashboardToast.success(context, successMessage);
    } catch (e) {
      if (!context.mounted) return;
      DashboardToast.error(context, AppException.friendly(e));
    }
  }

  Future<void> _toggleVisible(
    BuildContext context,
    WidgetRef ref,
    AdminAccess admin,
    FeatureItem item,
    bool value,
  ) async {
    if (value == item.isVisible) return;
    if (!value && (item.isVisible || item.isEnabled)) {
      final confirmed = await ConfirmDialog.confirm(
        context: context,
        title: 'إخفاء القسم',
        message:
            'سيختفي «${item.title}» من قائمة المستخدمين مع بقاء إعداداته محفوظة. هل تريد المتابعة؟',
        confirmLabel: 'إخفاء',
        danger: true,
      );
      if (!confirmed || !context.mounted) return;
    }
    await _save(
      context,
      ref,
      () => ref
          .read(featuresRepositoryProvider)
          .upsert(item.copyWith(isVisible: value), admin),
      'تم تحديث ظهور القسم',
    );
  }

  Future<void> _toggleEnabled(
    BuildContext context,
    WidgetRef ref,
    AdminAccess admin,
    FeatureItem item,
    bool value,
  ) async {
    if (value == item.isEnabled) return;
    if (!value) {
      final confirmed = await ConfirmDialog.confirm(
        context: context,
        title: 'تعطيل القسم',
        message:
            'سيتوقف «${item.title}» عن العمل عند محاولة المستخدمين استخدامه، '
            'وقد يظل ظاهراً لهم. هل تريد المتابعة؟',
        confirmLabel: 'تعطيل',
        danger: true,
      );
      if (!confirmed || !context.mounted) return;
    }
    await _save(
      context,
      ref,
      () => ref
          .read(featuresRepositoryProvider)
          .upsert(item.copyWith(isEnabled: value), admin),
      'تم تحديث حالة عمل القسم',
    );
  }

  Future<void> _reorder(
    BuildContext context,
    WidgetRef ref,
    AdminAccess admin,
    List<FeatureItem> items,
    int index,
    int newIndex,
  ) async {
    if (newIndex < 0 || newIndex >= items.length) return;
    final reordered = List<FeatureItem>.from(items);
    final moved = reordered.removeAt(index);
    reordered.insert(newIndex, moved);
    final ordered = <FeatureItem>[
      for (var i = 0; i < reordered.length; i++)
        reordered[i].copyWith(sortOrder: i),
    ];
    await _save(
      context,
      ref,
      () => ref.read(featuresRepositoryProvider).saveOrder(ordered, admin),
      'تم حفظ الترتيب الجديد',
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AdminAccess admin,
    FeatureItem item,
  ) async {
    final confirmed = await ConfirmDialog.confirm(
      context: context,
      title: 'حذف القسم',
      message:
          'سيتم حذف «${item.title}» من إعدادات الأقسام نهائياً. هل أنت متأكد؟',
      confirmLabel: 'حذف',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await _save(
      context,
      ref,
      () => ref.read(featuresRepositoryProvider).delete(item.id, admin),
      'تم حذف القسم',
    );
  }

  Future<void> _showAddFeatureDialog(
    BuildContext context,
    WidgetRef ref,
    AdminAccess admin,
  ) async {
    final created = await showDialog<FeatureItem>(
      context: context,
      builder: (dialogContext) => const _AddFeatureDialog(),
    );
    if (created == null || !context.mounted) return;
    await _save(
      context,
      ref,
      () => ref.read(featuresRepositoryProvider).upsert(created, admin),
      'تمت إضافة القسم إلى الإعدادات',
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.item,
    required this.index,
    required this.total,
    required this.canWrite,
    required this.onToggleVisible,
    required this.onToggleEnabled,
    required this.onMove,
    required this.onDelete,
  });

  final FeatureItem item;
  final int index;
  final int total;
  final bool canWrite;
  final ValueChanged<bool> onToggleVisible;
  final ValueChanged<bool> onToggleEnabled;
  final ValueChanged<int> onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 680;
    final platformsText = item.platforms.isEmpty
        ? 'كل المنصات'
        : item.platforms.join(' · ');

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
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title.trim().isEmpty ? 'قسم بلا عنوان' : item.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (item.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        StatusBadge(
                          label: 'الترتيب: ${item.sortOrder}',
                          status: 'info',
                        ),
                        StatusBadge(label: platformsText, status: 'info'),
                        if (!item.isVisible)
                          const StatusBadge(label: 'مخفي', status: 'off'),
                        if (!item.isEnabled)
                          const StatusBadge(label: 'معطّل', status: 'error'),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isCompact) ...[const SizedBox(width: 8), _buildControls()],
            ],
          ),
          if (isCompact) ...[const SizedBox(height: 10), _buildControls()],
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 2,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Tooltip(
          message: 'ظاهر للمستخدم',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ظاهر',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Switch(
                value: item.isVisible,
                onChanged: canWrite ? onToggleVisible : null,
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'يعمل عند الاستخدام',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'يعمل',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Switch(
                value: item.isEnabled,
                onChanged: canWrite ? onToggleEnabled : null,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'تحريك للأعلى',
          icon: const Icon(Icons.arrow_upward, size: 20),
          onPressed: canWrite && index > 0 ? () => onMove(index - 1) : null,
        ),
        IconButton(
          tooltip: 'تحريك للأسفل',
          icon: const Icon(Icons.arrow_downward, size: 20),
          onPressed: canWrite && index < total - 1
              ? () => onMove(index + 1)
              : null,
        ),
        IconButton(
          tooltip: 'حذف القسم',
          icon: const Icon(
            Icons.delete_outline,
            size: 20,
            color: AppTheme.danger,
          ),
          onPressed: canWrite ? onDelete : null,
        ),
      ],
    );
  }
}

class _AddFeatureDialog extends StatefulWidget {
  const _AddFeatureDialog();

  @override
  State<_AddFeatureDialog> createState() => _AddFeatureDialogState();
}

class _AddFeatureDialogState extends State<_AddFeatureDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _sortOrderController = TextEditingController(text: '0');
  bool _android = false;
  bool _ios = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final platforms = <String>[if (_android) 'android', if (_ios) 'ios'];
    Navigator.of(context).pop(
      FeatureItem(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
        platforms: platforms,
        isVisible: true,
        isEnabled: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إضافة قسم'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const InfoBanner(
                  tone: 'warn',
                  text:
                      'إضافة قسم هنا تُعدّ بيانات إعداد فقط، ولا تُنشئ شاشة جديدة في تطبيق Flutter. '
                      'يلزم دعم واجهة القسم في تطبيق الموبايل أولاً حتى يظهر ويعمل للمستخدمين.',
                ),
                TextFormField(
                  controller: _titleController,
                  textDirection: TextDirection.rtl,
                  decoration: const InputDecoration(labelText: 'عنوان القسم *'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'عنوان القسم مطلوب.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  textDirection: TextDirection.rtl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'الوصف (اختياري)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sortOrderController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'ترتيب العرض (sort_order)',
                    helperText: 'يُستخدم لترتيب الأقسام تصاعدياً',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    return int.tryParse(value.trim()) == null
                        ? 'أدخل رقماً صحيحاً.'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'المنصات (اختياري: تركهما فارغاً يعني كل المنصات)',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _android,
                  title: const Text('أندرويد (android)'),
                  onChanged: (value) =>
                      setState(() => _android = value ?? false),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: _ios,
                  title: const Text('iOS (ios)'),
                  onChanged: (value) => setState(() => _ios = value ?? false),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _submit, child: const Text('إضافة')),
      ],
    );
  }
}
