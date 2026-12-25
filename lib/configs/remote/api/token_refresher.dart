import 'package:blob_flutter/configs/remote/api/auth/zitadel_auth.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:flutter/foundation.dart';

/// Single-flight token refresh shared by every request.
abstract final class TokenRefresher {
  static Future<bool>? _inFlight;

  /// Refresh this long before expiry. The API treats a stale token as a guest
  /// and answers 200, so waiting for a 401 would silently drop member data.
  static const _leeway = Duration(seconds: 60);

  @visibleForTesting
  static Future<RefreshOutcome> Function(String refreshToken) grant =
      ZitadelAuth.refresh;

  /// Called once the server has rejected the refresh token.
  static VoidCallback? onSessionExpired;

  static Future<bool> refresh() =>
      _inFlight ??= _refresh().whenComplete(() => _inFlight = null);

  static Future<void> refreshIfExpiring() async {
    if (await secureStorage.accessToken == null) return;
    final expiresAt = await secureStorage.accessTokenExpiresAt;
    if (expiresAt == null) return;
    if (DateTime.now().add(_leeway).isBefore(expiresAt)) return;
    await refresh();
  }

  static Future<bool> _refresh() async {
    final token = await secureStorage.refreshToken;
    final outcome = token == null || token.isEmpty
        ? RefreshOutcome.rejected
        : await grant(token);
    if (outcome == RefreshOutcome.rejected) {
      await secureStorage.clearTokens();
      onSessionExpired?.call();
    }
    return outcome == RefreshOutcome.refreshed;
  }
}
