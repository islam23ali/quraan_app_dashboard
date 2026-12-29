import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firebase_service.dart';

final firebaseStatusProvider = FutureProvider<Map<String, ServiceStatus>>(
  (ref) => FirebaseService.probeServices(),
);
