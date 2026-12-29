import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common_widgets.dart';

/// لا تُعرض أي أرقام أو رسوم قبل توفر بيانات تحليلية حقيقية.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const EmptyState(
              icon: Icons.analytics_outlined,
              title: 'لا توجد بيانات تحليلية حقيقية بعد',
              message:
                  'تُعرض التحليلات فقط عند توفر Firebase Analytics Events '
                  'أو بيانات مجمّعة (Aggregated) محفوظة في Firestore أو BigQuery؛ '
                  'ولا تُستخدم أي أرقام تقديرية أو بيانات تجريبية.\n\n'
                  'الأهداف المستقبلية: المستخدمون النشطون، النشاط اليومي والشهري، '
                  'استخدام الأقسام، قراءات القرآن الكريم، إكمال الأذكار، التسبيح، '
                  'المقارنة شهراً بشهر، وفلاتر حسب التاريخ والمنصة.',
            ),
          ),
        ),
      ),
    );
  }
}
