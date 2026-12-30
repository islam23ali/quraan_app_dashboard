import 'package:flutter_test/flutter_test.dart';
import 'package:quraan_admin_dashboard/features/app_config/domain/app_config_model.dart';

void main() {
  group('AppConfigModel.seasonalFeatures', () {
    test('المفاتيح الخمسة الثابتة تُهيّأ بقيمة افتراضية معطّلة عند غياب القسم', () {
      final model = AppConfigModel.fromMap(const <String, dynamic>{});

      expect(model.seasonalFeatures.keys, containsAll(AppConfigModel.fixedSeasonalKeys));
      for (final key in AppConfigModel.fixedSeasonalKeys) {
        expect(model.seasonalFeatures[key], {'enabled': false});
        expect(model.seasonalFeatures[key]!['enabled'], isA<bool>());
      }
      expect(model.toMap()['seasonal_features'], isA<Map<String, dynamic>>());
    });

    test('يحفظ القيم المنطقية والحقول الإضافية داخل المزايا الثابتة', () {
      final model = AppConfigModel.fromMap(<String, dynamic>{
        'seasonal_features': <String, dynamic>{
          'ramadan': <String, dynamic>{
            'enabled': true,
            'label': 'شهر رمضان المبارك',
            'custom_flag': 42,
          },
          'eid_fitr': <String, dynamic>{'enabled': true},
        },
      });

      expect(model.seasonalFeatures['ramadan']!['enabled'], isTrue);
      expect(model.seasonalFeatures['ramadan']!['label'], 'شهر رمضان المبارك');
      expect(model.seasonalFeatures['ramadan']!['custom_flag'], 42);
      expect(model.seasonalFeatures['eid_fitr']!['enabled'], isTrue);
      expect(model.seasonalFeatures['eid_adha']!['enabled'], isFalse);
      expect(model.validate(), isEmpty);

      final serialized = model.toMap()['seasonal_features'] as Map<String, dynamic>;
      expect(serialized['ramadan'], model.seasonalFeatures['ramadan']);
      expect(serialized['ramadan']!['enabled'], isA<bool>());
    });

    test('يحفظ المفاتيح العلوية غير المعروفة والمزايا الموسمية المخصصة', () {
      final source = <String, dynamic>{
        'api': <String, dynamic>{'base_url': 'https://example.com'},
        'future_top_level': <String, dynamic>{'flag': true},
        'custom_extra': 'keep-me',
        'seasonal_features': <String, dynamic>{
          'ramadan': <String, dynamic>{'enabled': true},
          'eid_2027': <String, dynamic>{
            'enabled': true,
            'label': 'عيد ٢٠٢٧',
            'extra': 'preserved',
          },
        },
      };

      final model = AppConfigModel.fromMap(source);
      final map = model.toMap();

      expect(model.unknownTopLevelKeys['future_top_level'], {'flag': true});
      expect(model.unknownTopLevelKeys['custom_extra'], 'keep-me');
      expect(map['future_top_level'], {'flag': true});
      expect(map['custom_extra'], 'keep-me');
      expect(map['api'], containsPair('base_url', 'https://example.com'));
      expect(model.seasonalFeatures['eid_2027']!['enabled'], isTrue);
      expect(model.seasonalFeatures['eid_2027']!['label'], 'عيد ٢٠٢٧');
      expect(model.seasonalFeatures['eid_2027']!['extra'], 'preserved');
      final seasonal = map['seasonal_features'] as Map<String, dynamic>;
      expect(seasonal['eid_2027'], model.seasonalFeatures['eid_2027']);
      expect(model.validate(), isEmpty);
    });

    test('التحقق يرفض المفاتيح غير الصالحة و enabled غير المنطقي', () {
      final model = AppConfigModel(
        seasonalFeatures: <String, Map<String, dynamic>>{
          ...AppConfigModel.defaultSeasonalFeatures,
          'Bad-Key': <String, dynamic>{'enabled': 'true'},
          'valid_custom': <String, dynamic>{'enabled': 1},
        },
      );

      final errors = model.validate();

      expect(errors.any((e) => e.contains('Bad-Key')), isTrue);
      expect(errors.any((e) => e.contains('منطقية')), isTrue);
    });

    test('التحقق يرفض تجاوز عدد المزايا أو طول اسم العرض', () {
      final tooMany = <String, Map<String, dynamic>>{
        for (var i = 0; i < AppConfigModel.maxSeasonalKeys + 1; i++)
          'custom_$i': <String, dynamic>{'enabled': false},
      };
      expect(
        AppConfigModel(seasonalFeatures: tooMany).validate(),
        anyOf(contains(contains('الحد الأقصى'))),
      );

      final longLabel = AppConfigModel(
        seasonalFeatures: <String, Map<String, dynamic>>{
          ...AppConfigModel.defaultSeasonalFeatures,
          'ramadan': <String, dynamic>{
            'enabled': true,
            'label': 'أ' * (AppConfigModel.maxSeasonalLabelLength + 1),
          },
        },
      );
      expect(longLabel.validate(), anyOf(contains(contains('حرفاً'))));
    });

    test('تسميات المزايا الثابتة عربية ويمكن تغييرها دون تغيير المفتاح', () {
      expect(AppConfigModel.seasonalLabelFor('ramadan'), 'رمضان');
      expect(AppConfigModel.seasonalLabelFor('eid_fitr'), 'عيد الفطر');
      expect(AppConfigModel.seasonalLabelFor('eid_adha'), 'عيد الأضحى');
      expect(AppConfigModel.seasonalLabelFor('nisf_shaban'), 'نصف شعبان');
      expect(AppConfigModel.seasonalLabelFor('fasting'), 'الصيام');

      const custom = <String, dynamic>{'enabled': true, 'label': 'شهر الخير'};
      expect(
        AppConfigModel.displaySeasonalLabel('ramadan', custom),
        'شهر الخير',
      );
    });
  });
}
