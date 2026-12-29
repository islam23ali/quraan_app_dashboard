import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/app_config/data/app_config_repository.dart';

final appNameProvider = FutureProvider<String>(
  (ref) => ref.watch(appConfigRepositoryProvider).getAppDisplayName(),
);
