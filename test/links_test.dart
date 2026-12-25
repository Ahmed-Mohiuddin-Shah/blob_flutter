import 'package:blob_flutter/configs/utils/xutils.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('web links open even when the system claims it cannot', () async {
    final opened = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          (call) async {
            if (call.method == 'canLaunch') return false;
            opened.add((call.arguments as Map)['url']);
            return true;
          },
        );
    await XUtils.launchURL('https://example.com/a');
    await XUtils.launchURL('example.com/b');
    await XUtils.launchURL('intent://x#Intent;end');
    await XUtils.launchURL('javascript://x');
    expect(opened, ['https://example.com/a', 'https://example.com/b']);
  });
}
