import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_security/security/secure_token_store.dart';
import 'package:week15_security/security/security_status_page.dart';

void main() {
  testWidgets('self-test secure storage berstatus LULUS', (tester) async {
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      <String, String>{},
    );
    final store = SecureTokenStore(const FlutterSecureStorage());

    await tester.pumpWidget(
      MaterialApp(home: SecurityStatusPage(tokenStore: store)),
    );

    expect(find.textContaining('Belum diuji'), findsOneWidget);

    await tester.tap(find.byKey(const Key('run-storage-self-test')));
    await tester.pumpAndSettle();

    expect(find.textContaining('LULUS'), findsOneWidget);
    expect(find.textContaining('GAGAL'), findsNothing);
  });
}
