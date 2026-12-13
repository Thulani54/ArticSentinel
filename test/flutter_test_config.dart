import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:artic_sentinel/services/secure_session_store.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // Requests read the session token, which first checks SharedPreferences for
    // a legacy token; tests that need stored values set their own afterwards.
    SharedPreferences.setMockInitialValues({});
    SecureSessionStore.instance.resetPendingOperationsForTest();
  });
  await testMain();
}
