import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    await signOut();
    EnvConfigs.testValues = {
      'BASE_URL': 'https://blob.test',
      'ZITADEL_ISSUER': 'https://login.test',
      'ZITADEL_CLIENT_ID': 'app',
      'ZITADEL_REDIRECT_URL': 'test:/oauthredirect',
    };
  });

  testWidgets('a new person creates an account and lands signed in', (t) async {
    final prompts = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('crossingthestreams.io/flutter_appauth'),
      (call) async {
        prompts.add((call.arguments as Map)['promptValues']);
        return {'accessToken': 'token', 'refreshToken': 'r'};
      },
    );
    api.on('GET /api/me', {
      'id': '9',
      'username': 'ada_123456',
      'displayName': 'Ada',
      'role': 'user',
      'accountStatus': 'active',
    });

    await t.openApp('/profile');
    expect(find.text('Sign in'), findsOneWidget);
    await t.shot('sign_up_gate');
    await t.tap(find.text('Create account'));
    await t.settle();

    expect(prompts, [
      ['create'],
    ]);
    expect(find.text('Ada'), findsOneWidget);
    // They can't upload yet, and are told why.
    expect(find.text('For members'), findsOneWidget);
    await t.shot('sign_up_done');
  });
}
