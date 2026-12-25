import 'dart:convert';

/// Why BLOB's server would refuse [token], in words for the log. The server
/// only says "Unauthorized". Never contains the token itself.
String whyRefused(
  String? token, {
  required String issuer,
  required String apiClientId,
  DateTime? now,
}) {
  if (token == null || token.isEmpty) return 'there is no access token';
  final parts = token.split('.');
  if (parts.length != 3) {
    return 'the access token is opaque, not a JWT. In Zitadel, set the '
        "app's Token Settings > Auth Token Type to JWT";
  }
  final Map<String, dynamic> claims;
  try {
    claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    ) as Map<String, dynamic>;
  } catch (_) {
    return 'the access token cannot be read';
  }
  final wanted = issuer.replaceAll(RegExp(r'/+$'), '');
  if (claims['iss'] != wanted) {
    return 'the token is from ${claims['iss']}, not $wanted';
  }
  final aud = claims['aud'];
  final audience = aud is List ? aud : [aud];
  if (!audience.contains(apiClientId)) {
    return 'its audience $audience lacks the API client id $apiClientId';
  }
  final exp = claims['exp'];
  final at = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
  if (exp is num && exp < at) return 'the access token has expired';
  return 'the token looks right, so the server has no account for this login, '
      'or uses another issuer or API client id';
}
