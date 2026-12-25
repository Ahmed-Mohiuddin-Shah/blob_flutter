import 'package:blob_flutter/configs/remote/api/auth/zitadel_auth.dart';
import 'package:blob_flutter/configs/remote/api/token_refresher.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var grants = 0;
  var expired = 0;

  void answer(RefreshOutcome outcome) => TokenRefresher.grant = (_) async {
    grants++;
    if (outcome == RefreshOutcome.refreshed) {
      await secureStorage.saveTokens(
        accessToken: 'new',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
    }
    return outcome;
  };

  Future<void> signedIn({Duration left = const Duration(seconds: 5)}) =>
      secureStorage.saveTokens(
        accessToken: 'old',
        refreshToken: 'refresh',
        expiresAt: DateTime.now().add(left),
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    secureStorage.resetCache();
    grants = expired = 0;
    TokenRefresher.onSessionExpired = () => expired++;
  });

  test('a token about to expire is replaced, and the session stays', () async {
    await signedIn();
    answer(RefreshOutcome.refreshed);
    await TokenRefresher.refreshIfExpiring();
    expect(await secureStorage.accessToken, 'new');
    expect(await secureStorage.refreshToken, 'refresh');
    expect(expired, 0);
  });

  test('a fresh token, or none, is left alone', () async {
    answer(RefreshOutcome.refreshed);
    await TokenRefresher.refreshIfExpiring();
    await signedIn(left: const Duration(hours: 1));
    await TokenRefresher.refreshIfExpiring();
    expect(grants, 0);
  });

  test('a rejected refresh token ends the session', () async {
    await signedIn();
    answer(RefreshOutcome.rejected);
    expect(await TokenRefresher.refresh(), isFalse);
    expect(await secureStorage.accessToken, isNull);
    expect(await secureStorage.refreshToken, isNull);
    expect(expired, 1);
  });

  test('being offline does not sign anyone out', () async {
    await signedIn();
    answer(RefreshOutcome.unavailable);
    expect(await TokenRefresher.refresh(), isFalse);
    expect(await secureStorage.accessToken, 'old');
    expect(await secureStorage.refreshToken, 'refresh');
    expect(expired, 0);
  });

  test('requests at the same time share one refresh', () async {
    await signedIn();
    answer(RefreshOutcome.refreshed);
    await Future.wait([for (var i = 0; i < 5; i++) TokenRefresher.refresh()]);
    expect(grants, 1);
    await TokenRefresher.refresh();
    expect(grants, 2);
  });
}
