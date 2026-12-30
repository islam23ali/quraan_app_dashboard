import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// نموذج إعدادات التطبيق. القيم الافتراضية فارغة/false فقط، ولا تُملأ ببيانات وهمية.
class AppConfigModel {
  const AppConfigModel({
    this.api = const ApiConfig(),
    this.appMode = const AppModeConfig(),
    this.android = const PlatformConfig(),
    this.ios = const PlatformConfig(),
    this.features = const <String, bool>{'enable_payment': false},
    this.integrations = const IntegrationsConfig(),
    this.messages = const MessagesConfig(),
    this.version = const VersionConfig(),
    this.seasonalFeatures = defaultSeasonalFeatures,
    this.metadata,
    this.unknownTopLevelKeys = const <String, dynamic>{},
  });

  static const List<String> fixedSeasonalKeys = <String>[
    'ramadan',
    'eid_fitr',
    'eid_adha',
    'nisf_shaban',
    'fasting',
  ];

  static const Map<String, String> seasonalLabels = <String, String>{
    'ramadan': 'رمضان',
    'eid_fitr': 'عيد الفطر',
    'eid_adha': 'عيد الأضحى',
    'nisf_shaban': 'نصف شعبان',
    'fasting': 'الصيام',
  };

  static const Map<String, Map<String, dynamic>> defaultSeasonalFeatures =
      <String, Map<String, dynamic>>{
        'ramadan': <String, dynamic>{'enabled': false},
        'eid_fitr': <String, dynamic>{'enabled': false},
        'eid_adha': <String, dynamic>{'enabled': false},
        'nisf_shaban': <String, dynamic>{'enabled': false},
        'fasting': <String, dynamic>{'enabled': false},
      };

  final ApiConfig api;
  final AppModeConfig appMode;
  final PlatformConfig android;
  final PlatformConfig ios;
  final Map<String, bool> features;
  final IntegrationsConfig integrations;
  final MessagesConfig messages;
  final VersionConfig version;
  final Map<String, Map<String, dynamic>> seasonalFeatures;
  final ConfigMetadata? metadata;

  /// مفاتيح غير معروفة في المستند الحالي تُحفظ كما هي لتفادي كسر تطبيق الموبايل.
  final Map<String, dynamic> unknownTopLevelKeys;

  factory AppConfigModel.empty() => const AppConfigModel();

  factory AppConfigModel.fromMap(Map<String, dynamic> map) {
    final known = <String>{
      'api',
      'app_mode',
      'android',
      'ios',
      'features',
      'integrations',
      'messages',
      'version',
      'seasonal_features',
      'updated_at',
      'updated_by_uid',
      'updated_by_email',
    };
    return AppConfigModel(
      api: ApiConfig.fromMap(asMap(map['api'])),
      appMode: AppModeConfig.fromMap(asMap(map['app_mode'])),
      android: PlatformConfig.fromMap(asMap(map['android'])),
      ios: PlatformConfig.fromMap(asMap(map['ios'])),
      features: _parseFeatures(asMap(map['features'])),
      integrations: IntegrationsConfig.fromMap(asMap(map['integrations'])),
      messages: MessagesConfig.fromMap(asMap(map['messages'])),
      version: VersionConfig.fromMap(asMap(map['version'])),
      seasonalFeatures: _parseSeasonalFeatures(asMap(map['seasonal_features'])),
      metadata: ConfigMetadata.fromMap(map),
      unknownTopLevelKeys: Map.fromEntries(
        map.entries.where((e) => !known.contains(e.key)),
      ),
    );
  }

  static Map<String, dynamic> asMap(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static String asString(Object? value) =>
      value == null ? '' : value.toString();

  static bool asBool(Object? value, [bool fallback = false]) =>
      value is bool ? value : fallback;

  static Map<String, bool> _parseFeatures(Map<String, dynamic> map) {
    if (map.isEmpty) return const <String, bool>{'enable_payment': false};
    return map.map((key, value) => MapEntry(key, value == true));
  }

  static final RegExp seasonalKeyPattern = RegExp(r'^[a-z][a-z0-9_]*$');
  static const int maxSeasonalKeys = 40;
  static const int maxSeasonalLabelLength = 80;

  /// يُكمل المفاتيح الثابتة الخمسة بقيم افتراضية، ويحفظ أي مفاتيح وحقول إضافية كما هي.
  static Map<String, Map<String, dynamic>> _parseSeasonalFeatures(
    Map<String, dynamic> map,
  ) {
    final parsed = <String, Map<String, dynamic>>{};
    for (final key in fixedSeasonalKeys) {
      final raw = map[key];
      final entry = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};
      parsed[key] = <String, dynamic>{
        ...entry,
        if (entry['enabled'] is bool)
          'enabled': entry['enabled']!
        else
          'enabled': false,
      };
    }
    for (final entry in map.entries) {
      if (parsed.containsKey(entry.key)) continue;
      final value = entry.value is Map
          ? Map<String, dynamic>.from(entry.value as Map)
          : <String, dynamic>{};
      parsed[entry.key] = <String, dynamic>{
        ...value,
        'enabled': value['enabled'] is bool ? value['enabled']! : false,
      };
    }
    return parsed;
  }

  /// الاسم العربي المعروض لمفتاح موسمي؛ يعود للاسم المخصّص إن وُجد ثم للمفتاح نفسه.
  static String seasonalLabelFor(String key) {
    final fixed = seasonalLabels[key];
    if (fixed != null) return fixed;
    return key;
  }

  static String displaySeasonalLabel(String key, Map<String, dynamic> entry) {
    final custom = entry['label'];
    if (custom is String && custom.trim().isNotEmpty) return custom.trim();
    return seasonalLabelFor(key);
  }

  /// دمج التعديلات داخل المستند الحالي مع الحفاظ على أي مفاتيح إضافية.
  Map<String, dynamic> toMap({ConfigMetadata? metadata}) {
    final result = <String, dynamic>{
      ...unknownTopLevelKeys,
      'api': api.toMap(),
      'app_mode': appMode.toMap(),
      'android': android.toMap(),
      'ios': ios.toMap(),
      'features': features,
      'integrations': integrations.toMap(),
      'messages': messages.toMap(),
      'version': version.toMap(),
      'seasonal_features': <String, dynamic>{
        ...seasonalFeatures.map(
          (key, entry) => MapEntry(key, Map<String, dynamic>.from(entry)),
        ),
      },
    };
    final meta = metadata ?? this.metadata;
    if (meta != null) result.addAll(meta.toMap());
    return result;
  }

  /// يُستخدم لحساب أسماء الحقول التي تغيّرت فقط في سجل التدقيق.
  Map<String, Map<String, dynamic>> changedFieldsFrom(AppConfigModel other) {
    final changes = <String, Map<String, dynamic>>{};
    void compare(
      String section,
      Map<String, dynamic> a,
      Map<String, dynamic> b,
    ) {
      final diff = <String, dynamic>{};
      for (final entry in a.entries) {
        if (b[entry.key] != entry.value) {
          // لا نسجّل قيم المفاتيح الحساسة، فقط أسماء الحقول.
          diff[entry.key] = {'changed': true};
        }
      }
      for (final key in b.keys) {
        if (!a.containsKey(key)) diff[key] = {'changed': true};
      }
      if (diff.isNotEmpty) changes[section] = diff;
    }

    compare('api', api.toMap(), other.api.toMap());
    compare('app_mode', appMode.toMap(), other.appMode.toMap());
    compare('android', android.toMap(), other.android.toMap());
    compare('ios', ios.toMap(), other.ios.toMap());
    compare('features', features, other.features);
    compare('integrations', integrations.toMap(), other.integrations.toMap());
    compare('messages', messages.toMap(), other.messages.toMap());
    compare('version', version.toMap(), other.version.toMap());
    for (final entry in seasonalFeatures.entries) {
      compare(
        'seasonal_features.${entry.key}',
        entry.value,
        other.seasonalFeatures[entry.key] ?? const <String, dynamic>{},
      );
    }
    for (final key in other.seasonalFeatures.keys) {
      if (!seasonalFeatures.containsKey(key)) {
        changes['seasonal_features.$key'] = {'changed': true};
      }
    }
    return changes;
  }

  /// التحقق من صحة الحقول دون اختراع قيم. يُرجع قائمة أخطاء عربية.
  List<String> validate() {
    final errors = <String>[];
    void checkUrl(String? value, String label) {
      if (value == null || value.trim().isEmpty) return;
      final uri = Uri.tryParse(value.trim());
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        errors.add('$label: رابط غير صالح.');
        return;
      }
      if (uri.scheme != 'https' &&
          !(uri.scheme == 'http' && uri.host == 'localhost')) {
        errors.add(
          '$label: يجب أن يبدأ بـ https:// (أو http://localhost للتطوير).',
        );
      }
    }

    void checkVersion(String? value, String label) {
      if (value == null || value.trim().isEmpty) return;
      if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(value.trim())) {
        errors.add('$label: صيغة الإصدار يجب أن تكون مثل 1.0.0.');
      }
    }

    checkUrl(api.baseUrl, 'base_url');
    checkUrl(api.baseUrlTest, 'base_url_test');
    checkUrl(api.imageBaseUrl, 'image_base_url');
    checkUrl(api.imageBaseUrlTest, 'image_base_url_test');
    checkUrl(integrations.socketUrl, 'socket_url');
    checkUrl(integrations.socketUrlTest, 'socket_url_test');
    checkUrl(android.storeUrl, 'android.store_url');
    checkUrl(ios.storeUrl, 'ios.store_url');
    checkUrl(version.androidStoreUrl, 'android_store_url');
    checkUrl(version.iosStoreUrl, 'ios_store_url');

    checkVersion(android.latestVersion, 'android.latest_version');
    checkVersion(android.minSupportedVersion, 'android.min_supported_version');
    checkVersion(ios.latestVersion, 'ios.latest_version');
    checkVersion(ios.minSupportedVersion, 'ios.min_supported_version');
    checkVersion(version.latestVersionAndroid, 'latest_version_android');
    checkVersion(version.latestVersionIos, 'latest_version_ios');
    checkVersion(
      version.minSupportedVersionAndroid,
      'min_supported_version_android',
    );
    checkVersion(version.minSupportedVersionIos, 'min_supported_version_ios');

    if (appMode.isMaintenance && messages.maintenanceMessage.trim().isEmpty) {
      errors.add('رسالة الصيانة مطلوبة عند تفعيل وضع الصيانة.');
    }
    if (appMode.forceUpdate && messages.forceUpdateMessage.trim().isEmpty) {
      errors.add('رسالة التحديث الإجباري مطلوبة عند تفعيل Force Update.');
    }

    if (seasonalFeatures.length > maxSeasonalKeys) {
      errors.add(
        'عدد المزايا الموسمية يتجاوز الحد الأقصى ($maxSeasonalKeys ميزة).',
      );
    }
    for (final entry in seasonalFeatures.entries) {
      final key = entry.key;
      final value = entry.value;
      if (!seasonalKeyPattern.hasMatch(key)) {
        errors.add(
          'مفتاح الميزة الموسمية "$key" غير صالح: يبدأ بحرف إنجليزي صغير ثم أحرف صغيرة أو أرقام أو شرطة سفلية (_) فقط.',
        );
      }
      if (value['enabled'] is! bool) {
        errors.add(
          'حالة التفعيل للميزة الموسمية "$key" يجب أن تكون قيمة منطقية (bool).',
        );
      }
      final label = value['label'];
      if (label != null) {
        if (label is! String) {
          errors.add('اسم العرض للميزة الموسمية "$key" يجب أن يكون نصاً.');
        } else if (label.length > maxSeasonalLabelLength) {
          errors.add(
            'اسم العرض للميزة الموسمية "$key" يجب ألا يتجاوز $maxSeasonalLabelLength حرفاً.',
          );
        }
      }
    }
    return errors;
  }
}

class ApiConfig {
  const ApiConfig({
    this.baseUrl = '',
    this.baseUrlTest = '',
    this.imageBaseUrl = '',
    this.imageBaseUrlTest = '',
  });

  final String baseUrl;
  final String baseUrlTest;
  final String imageBaseUrl;
  final String imageBaseUrlTest;

  factory ApiConfig.fromMap(Map<String, dynamic> map) => ApiConfig(
    baseUrl: AppConfigModel.asString(map['base_url']),
    baseUrlTest: AppConfigModel.asString(map['base_url_test']),
    imageBaseUrl: AppConfigModel.asString(map['image_base_url']),
    imageBaseUrlTest: AppConfigModel.asString(map['image_base_url_test']),
  );

  Map<String, dynamic> toMap() => {
    'base_url': baseUrl,
    'base_url_test': baseUrlTest,
    'image_base_url': imageBaseUrl,
    'image_base_url_test': imageBaseUrlTest,
  };
}

class AppModeConfig {
  const AppModeConfig({
    this.forceUpdate = false,
    this.isDev = false,
    this.isMaintenance = false,
    this.showDialog = false,
  });

  final bool forceUpdate;
  final bool isDev;
  final bool isMaintenance;
  final bool showDialog;

  factory AppModeConfig.fromMap(Map<String, dynamic> map) => AppModeConfig(
    forceUpdate: AppConfigModel.asBool(map['force_update']),
    isDev: AppConfigModel.asBool(map['is_dev']),
    isMaintenance: AppConfigModel.asBool(map['is_maintenance']),
    showDialog: AppConfigModel.asBool(map['show_dialog']),
  );

  Map<String, dynamic> toMap() => {
    'force_update': forceUpdate,
    'is_dev': isDev,
    'is_maintenance': isMaintenance,
    'show_dialog': showDialog,
  };
}

class PlatformConfig {
  const PlatformConfig({
    this.forceUpdate = false,
    this.showDialog = false,
    this.latestVersion = '',
    this.minSupportedVersion = '',
    this.storeUrl = '',
  });

  final bool forceUpdate;
  final bool showDialog;
  final String latestVersion;
  final String minSupportedVersion;
  final String storeUrl;

  factory PlatformConfig.fromMap(Map<String, dynamic> map) => PlatformConfig(
    forceUpdate: AppConfigModel.asBool(map['force_update']),
    showDialog: AppConfigModel.asBool(map['show_dialog']),
    latestVersion: AppConfigModel.asString(map['latest_version']),
    minSupportedVersion: AppConfigModel.asString(map['min_supported_version']),
    storeUrl: AppConfigModel.asString(map['store_url']),
  );

  Map<String, dynamic> toMap() => {
    'force_update': forceUpdate,
    'show_dialog': showDialog,
    'latest_version': latestVersion,
    'min_supported_version': minSupportedVersion,
    'store_url': storeUrl,
  };
}

class IntegrationsConfig {
  const IntegrationsConfig({
    this.mapsApiKey = '',
    this.socketUrl = '',
    this.socketUrlTest = '',
  });

  /// مفتاح خرائط يُستخدم في تطبيق العميل: ليس سراً خاصاً، ولكن لا تضع فيه مفاتيح Backend.
  final String mapsApiKey;
  final String socketUrl;
  final String socketUrlTest;

  factory IntegrationsConfig.fromMap(Map<String, dynamic> map) =>
      IntegrationsConfig(
        mapsApiKey: AppConfigModel.asString(map['maps_api_key']),
        socketUrl: AppConfigModel.asString(map['socket_url']),
        socketUrlTest: AppConfigModel.asString(map['socket_url_test']),
      );

  Map<String, dynamic> toMap() => {
    'maps_api_key': mapsApiKey,
    'socket_url': socketUrl,
    'socket_url_test': socketUrlTest,
  };
}

class MessagesConfig {
  const MessagesConfig({
    this.forceUpdateMessage = '',
    this.maintenanceMessage = '',
    this.updateMessage = '',
    this.welcomeMessage = '',
  });

  final String forceUpdateMessage;
  final String maintenanceMessage;
  final String updateMessage;
  final String welcomeMessage;

  factory MessagesConfig.fromMap(Map<String, dynamic> map) => MessagesConfig(
    forceUpdateMessage: AppConfigModel.asString(map['forceUpdateMessage']),
    maintenanceMessage: AppConfigModel.asString(map['maintenanceMessage']),
    updateMessage: AppConfigModel.asString(map['updateMessage']),
    welcomeMessage: AppConfigModel.asString(map['welcomeMessage']),
  );

  Map<String, dynamic> toMap() => {
    'forceUpdateMessage': forceUpdateMessage,
    'maintenanceMessage': maintenanceMessage,
    'updateMessage': updateMessage,
    'welcomeMessage': welcomeMessage,
  };
}

class VersionConfig {
  const VersionConfig({
    this.latestVersionAndroid = '',
    this.latestVersionIos = '',
    this.minSupportedVersionAndroid = '',
    this.minSupportedVersionIos = '',
    this.androidStoreUrl = '',
    this.iosStoreUrl = '',
  });

  final String latestVersionAndroid;
  final String latestVersionIos;
  final String minSupportedVersionAndroid;
  final String minSupportedVersionIos;
  final String androidStoreUrl;
  final String iosStoreUrl;

  factory VersionConfig.fromMap(Map<String, dynamic> map) => VersionConfig(
    latestVersionAndroid: AppConfigModel.asString(
      map['latest_version_android'],
    ),
    latestVersionIos: AppConfigModel.asString(map['latest_version_ios']),
    minSupportedVersionAndroid: AppConfigModel.asString(
      map['min_supported_version_android'],
    ),
    minSupportedVersionIos: AppConfigModel.asString(
      map['min_supported_version_ios'],
    ),
    androidStoreUrl: AppConfigModel.asString(map['android_store_url']),
    iosStoreUrl: AppConfigModel.asString(map['ios_store_url']),
  );

  Map<String, dynamic> toMap() => {
    'latest_version_android': latestVersionAndroid,
    'latest_version_ios': latestVersionIos,
    'min_supported_version_android': minSupportedVersionAndroid,
    'min_supported_version_ios': minSupportedVersionIos,
    'android_store_url': androidStoreUrl,
    'ios_store_url': iosStoreUrl,
  };
}

class ConfigMetadata {
  const ConfigMetadata({
    this.updatedAt,
    this.updatedByUid = '',
    this.updatedByEmail = '',
  });

  final DateTime? updatedAt;
  final String updatedByUid;
  final String updatedByEmail;

  factory ConfigMetadata.fromMap(Map<String, dynamic> map) {
    final raw = map['updated_at'];
    DateTime? updatedAt;
    if (raw is Timestamp) {
      updatedAt = raw.toDate();
    } else if (raw is DateTime) {
      updatedAt = raw;
    } else if (raw is String) {
      updatedAt = DateTime.tryParse(raw);
    } else if (raw is int) {
      updatedAt = DateTime.fromMillisecondsSinceEpoch(raw);
    }
    return ConfigMetadata(
      updatedAt: updatedAt,
      updatedByUid: AppConfigModel.asString(map['updated_by_uid']),
      updatedByEmail: AppConfigModel.asString(map['updated_by_email']),
    );
  }

  Map<String, dynamic> toMap() => {
    'updated_at': FieldValue.serverTimestamp(),
    'updated_by_uid': updatedByUid,
    'updated_by_email': updatedByEmail,
  };

  Map<String, dynamic> toRtdbMap() => {
    'updated_at':
        updatedAt?.millisecondsSinceEpoch ??
        DateTime.now().millisecondsSinceEpoch,
    'updated_by_uid': updatedByUid,
    'updated_by_email': updatedByEmail,
  };

  String formatUpdatedAt(String locale) {
    if (updatedAt == null) return 'غير متوفر';
    return DateFormat('yyyy/MM/dd HH:mm', locale).format(updatedAt!.toLocal());
  }
}
