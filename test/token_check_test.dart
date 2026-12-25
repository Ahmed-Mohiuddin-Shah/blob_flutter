import 'dart:convert';

import 'package:blob_flutter/configs/remote/api/auth/token_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const issuer = 'https://login.example.com';
  final now = DateTime.utc(2026);
  final later = now.millisecondsSinceEpoch ~/ 1000 + 60;

  String jwt(Map<String, Object?> claims) {
    String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o)));
    return '${part({'alg': 'RS256'})}.${part(claims)}.secret-signature';
  }

  String why(String? token) =>
      whyRefused(token, issuer: '$issuer/', apiClientId: 'api', now: now);

  test('names the reason, and never the token', () {
    final good = {
      'iss': issuer,
      'aud': ['app', 'api'],
      'exp': later,
    };
    final cases = {
      'opaque-token': 'opaque',
      jwt({...good, 'iss': 'https://other.example.com'}): 'other.example.com',
      jwt({...good, 'aud': 'app'}): 'lacks the API client id',
      jwt({...good, 'exp': later - 120}): 'expired',
      jwt(good): 'no account',
      'a.b.c': 'cannot be read',
    };
    for (final MapEntry(key: token, value: reason) in cases.entries) {
      expect(why(token), contains(reason));
      expect(why(token), isNot(contains(token)));
    }
    expect(why(null), contains('no access token'));
  });
}
