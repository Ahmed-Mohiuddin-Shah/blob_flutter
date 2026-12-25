import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _access = 'accessToken';
  static const _refresh = 'refreshToken';
  static const _expires = 'accessTokenExpiresAt';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Last access token read or saved. Image requests need it synchronously.
  String? _cachedAccess;
  String? get cachedAccessToken => _cachedAccess;

  Future<String?> get accessToken async =>
      _cachedAccess ??= await _storage.read(key: _access);

  Future<String?> get refreshToken => _storage.read(key: _refresh);

  Future<DateTime?> get accessTokenExpiresAt async =>
      DateTime.tryParse(await _storage.read(key: _expires) ?? '');

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
    DateTime? expiresAt,
  }) async {
    _cachedAccess = accessToken;
    await _storage.write(key: _access, value: accessToken);
    if (refreshToken != null) {
      await _storage.write(key: _refresh, value: refreshToken);
    }
    if (expiresAt != null) {
      await _storage.write(
        key: _expires,
        value: expiresAt.toUtc().toIso8601String(),
      );
    } else {
      await _storage.delete(key: _expires);
    }
  }

  Future<void> clearTokens() async {
    _cachedAccess = null;
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
    await _storage.delete(key: _expires);
  }

  @visibleForTesting
  void resetCache() => _cachedAccess = null;
}

final SecureStorage secureStorage = SecureStorage();
