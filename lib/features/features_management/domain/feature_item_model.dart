import 'package:cloud_firestore/cloud_firestore.dart';

/// عنصر قسم/ميزة في التطبيق.
/// is_visible: هل القسم ظاهر للمستخدم؟
/// is_enabled: هل القسم يعمل عند محاولة استخدامه؟
class FeatureItem {
  const FeatureItem({
    required this.id,
    required this.title,
    this.description = '',
    this.isVisible = true,
    this.isEnabled = true,
    this.sortOrder = 0,
    this.platforms = const <String>[],
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final bool isVisible;
  final bool isEnabled;
  final int sortOrder;
  final List<String> platforms; // مثال: ['android', 'ios']، فارغة = كل المنصات
  final DateTime? updatedAt;

  factory FeatureItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return FeatureItem(
      id: doc.id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      isVisible: data['is_visible'] == true,
      isEnabled: data['is_enabled'] == true,
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 0,
      platforms: (data['platforms'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      updatedAt: _parseDate(data['updated_at']),
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    return null;
  }

  Map<String, dynamic> toMap({bool includeUpdatedAt = true}) => {
        'title': title.trim(),
        'description': description.trim(),
        'is_visible': isVisible,
        'is_enabled': isEnabled,
        'sort_order': sortOrder,
        'platforms': platforms,
        if (includeUpdatedAt) 'updated_at': FieldValue.serverTimestamp(),
      };

  FeatureItem copyWith({
    String? title,
    String? description,
    bool? isVisible,
    bool? isEnabled,
    int? sortOrder,
    List<String>? platforms,
  }) =>
      FeatureItem(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        isVisible: isVisible ?? this.isVisible,
        isEnabled: isEnabled ?? this.isEnabled,
        sortOrder: sortOrder ?? this.sortOrder,
        platforms: platforms ?? this.platforms,
        updatedAt: updatedAt,
      );
}
