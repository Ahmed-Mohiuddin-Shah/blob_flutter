import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:blob_flutter/configs/remote/api/auth/token_check.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

enum SignInResult { signedIn, cancelled, failed }

enum RefreshOutcome { refreshed, rejected, unavailable }

abstract final class ZitadelAuth {
  static const FlutterAppAuth _appAuth = FlutterAppAuth();

  static const _scopes = ['openid', 'profile', 'email', 'offline_access'];

  static bool get _configured =>
      EnvConfigs.zitadelClientId.isNotEmpty &&
      EnvConfigs.zitadelIssuer.isNotEmpty &&
      EnvConfigs.zitadelRedirectUrl.isNotEmpty;

  /// Issuer must be origin only; discovery is derived.
  static String get _discoveryUrl {
    final uri = Uri.parse(EnvConfigs.zitadelIssuer);
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port/.well-known/openid-configuration';
  }

  static Map<String, String> get _audience => {
    if (EnvConfigs.zitadelApiClientId.isNotEmpty)
      'audience': EnvConfigs.zitadelApiClientId,
  };

  /// With [create], the login page opens on its sign-up form. BLOB's server
  /// makes the account on the first request with the new token.
  static Future<SignInResult> signIn({bool create = false}) async {
    if (!_configured) {
      appLog.warning('Zitadel env incomplete — cannot sign in');
      return SignInResult.failed;
    }
    try {
      final result = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          EnvConfigs.zitadelClientId,
          EnvConfigs.zitadelRedirectUrl,
          discoveryUrl: _discoveryUrl,
          scopes: _scopes,
          promptValues: create ? const ['create'] : null,
          additionalParameters: _audience,
        ),
      );
      final access = result.accessToken;
      if (access == null || access.isEmpty) return SignInResult.failed;
      await secureStorage.saveTokens(
        accessToken: access,
        refreshToken: result.refreshToken,
        expiresAt: result.accessTokenExpirationDateTime,
      );
      return SignInResult.signedIn;
    } on FlutterAppAuthUserCancelledException {
      return SignInResult.cancelled;
    } catch (e, st) {
      appLog.severe('Zitadel sign-in failed: $e', e, st);
      return SignInResult.failed;
    }
  }

  /// Exchanges [refreshToken] for a new access token.
  ///
  /// Only an explicit OAuth rejection ends the session. A timeout or a dropped
  /// connection must not sign anyone out.
  static Future<RefreshOutcome> refresh(String refreshToken) async {
    if (!_configured) return RefreshOutcome.unavailable;
    try {
      final result = await _appAuth.token(
        TokenRequest(
          EnvConfigs.zitadelClientId,
          EnvConfigs.zitadelRedirectUrl,
          discoveryUrl: _discoveryUrl,
          refreshToken: refreshToken,
          scopes: _scopes,
          additionalParameters: _audience,
        ),
      );
      final access = result.accessToken;
      if (access == null || access.isEmpty) return RefreshOutcome.unavailable;
      await secureStorage.saveTokens(
        accessToken: access,
        refreshToken: result.refreshToken,
        expiresAt: result.accessTokenExpirationDateTime,
      );
      return RefreshOutcome.refreshed;
    } on FlutterAppAuthPlatformException catch (e) {
      final code = e.platformErrorDetails.error;
      appLog.warning('Token refresh failed: $code');
      return code == FlutterAppAuthOAuthError.invalidGrant
          ? RefreshOutcome.rejected
          : RefreshOutcome.unavailable;
    } catch (e) {
      appLog.warning('Token refresh failed: $e');
      return RefreshOutcome.unavailable;
    }
  }

  /// Logs why the server turned the current session down.
  static Future<void> logRefusal() async {
    final why = whyRefused(
      await secureStorage.accessToken,
      issuer: EnvConfigs.zitadelIssuer,
      apiClientId: EnvConfigs.zitadelApiClientId,
    );
    appLog.severe('BLOB refused the sign-in: $why');
  }

  static Future<void> signOut() => secureStorage.clearTokens();

  static Future<bool> hasSession() async {
    final token = await secureStorage.accessToken;
    return token != null && token.isNotEmpty;
  }
}
