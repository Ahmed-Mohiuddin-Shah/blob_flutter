import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Three settings that each broke signing in on Android. Nothing else catches
/// them: the build passes and the browser still returns to the app.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync()
      .replaceAll(RegExp('<!--.*?-->', dotAll: true), '');

  String activity(String name) =>
      RegExp('<activity[^>]*?>')
          .allMatches(manifest)
          .map((m) => m[0]!)
          .singleWhere((tag) => tag.contains('"$name"'));

  test('the sign-in reply reaches the screen that waits for it', () {
    final receiver = activity('net.openid.appauth.RedirectUriReceiverActivity');
    expect(activity('.MainActivity'), isNot(contains('taskAffinity')));
    expect(receiver, isNot(contains('launchMode')));
    expect(receiver, contains('Theme.AppCompat'));
  });
}
