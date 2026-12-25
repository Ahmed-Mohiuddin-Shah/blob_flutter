import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract final class EnvConfigs {
  const EnvConfigs._();

  /// Unprefixed keys (`BASE_URL`), so tests run without a flavor or `.env`.
  @visibleForTesting
  static Map<String, String>? testValues;

  static Future<void> init() => dotenv.load(fileName: '.env');

  /// `--dart-define=BASE_URL=http://localhost:3000` tries a local server.
  static const _localBase = String.fromEnvironment('BASE_URL');

  static String get baseUrl =>
      _localBase.isNotEmpty ? _localBase : get('BASE_URL');
  static String get zitadelIssuer => get('ZITADEL_ISSUER');
  static String get zitadelClientId => get('ZITADEL_CLIENT_ID');
  static String get zitadelRedirectUrl => get('ZITADEL_REDIRECT_URL');
  static String get zitadelApiClientId => get('ZITADEL_API_CLIENT_ID');

  static bool get measureEnabled {
    final raw = get('MEASURE_ENABLED', fallback: 'false').toLowerCase();
    return raw == 'true' || raw == '1';
  }

  /// Self-hosted Measure API / ingest base (native SDKs also read platform keys).
  static String get measureApiUrl => get('MEASURE_API_URL', fallback: '');

  static String get(String name, {String? fallback}) {
    final test = testValues;
    if (test != null) return test[name] ?? fallback ?? '';
    final flavor = appFlavor;
    if (flavor == null || flavor.isEmpty) {
      throw StateError('App flavor is not set. Run with --flavor dev|prod.');
    }
    final key = '${flavor.toUpperCase()}_$name';
    final value = dotenv.maybeGet(key)?.trim();
    if (value != null && value.isNotEmpty) return value;
    if (fallback != null) return fallback;
    return '';
  }
}
