import 'dart:io';
import 'dart:ui' as ui;

import 'package:blob_flutter/configs/app/global/app_globals.dart';
import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:blob_flutter/configs/routes/pending_deep_link.dart';
import 'package:blob_flutter/configs/routes/router.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:blob_flutter/data/repositories/preferences/shared_prefs.dart';
import 'package:blob_flutter/main.dart';
import 'package:blob_flutter/presentation/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

/// Set to a folder to write a PNG of every checked screen:
/// `flutter test test/screens_test.dart --dart-define=SHOTS=/tmp/shots`.
/// `SHOTS_MEDIA` may point at saved server pictures.
const _shots = String.fromEnvironment('SHOTS');
const _media = String.fromEnvironment('SHOTS_MEDIA');

const _boundary = GlobalObjectKey('shot');

late FakeApi api;
final _seen = <String>{};
final _problems = <String>[];
var _recording = false;

Future<void> loadFonts() async {
  final selawik = FontLoader('Selawik');
  for (final f in ['selawkl', 'selawk', 'selawksb', 'selawkb']) {
    selawik.addFont(rootBundle.load('assets/fonts/selawik/$f.ttf'));
  }
  final urdu = FontLoader('Noto Naskh Arabic')
    ..addFont(
      rootBundle.load('assets/fonts/noto_naskh_arabic/NotoNaskhArabic.ttf'),
    );
  await Future.wait([selawik.load(), urdu.load()]);
}

/// Call in `setUpAll`.
Future<void> bootHarness() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  EnvConfigs.testValues = {'BASE_URL': 'https://blob.test'};
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  await sharedPrefs.init();
  PackageInfo.setMockInitialValues(
    appName: 'BLOB',
    packageName: 'test',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final temp = Directory.systemTemp.createTempSync('blob_test');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => temp.path,
      );
  await loadFonts();
  AppImage.testProvider = _picture;
  PendingDeepLink.homeReady = true;
}

ImageProvider _picture(String url) {
  if (_media.isNotEmpty) {
    final path = Uri.parse(url).path.replaceAll('/', '_');
    final file = File('$_media/$path.bin');
    if (file.existsSync()) return MemoryImage(file.readAsBytesSync());
  }
  return MemoryImage(File('test/fixtures/sticker.png').readAsBytesSync());
}

FakeApi installApi() {
  api = FakeApi.install()
    ..on('GET /api/stickers', FakeApi.fixture('stickers'))
    ..on('GET /api/stickers/37', FakeApi.fixture('stickers_37'))
    ..on('GET /api/categories', FakeApi.fixture('categories'))
    ..on('GET /api/collections', FakeApi.fixture('collections'))
    ..on('GET /api/sheets', FakeApi.fixture('sheets'))
    ..on('GET /api/packs', FakeApi.fixture('packs'))
    ..on('GET /api/blobbers', FakeApi.fixture('blobbers'))
    ..on('GET /api/legal/about', FakeApi.fixture('legal_about'));
  return api;
}

Future<void> signInAs(String role, {String status = 'active'}) async {
  api.on('GET /api/me', {
    'id': '1',
    'username': 'testmember',
    'displayName': 'Test Member',
    'email': 'member@example.com',
    'role': role,
    'accountStatus': status,
  });
  await secureStorage.saveTokens(accessToken: 'token', refreshToken: 'r');
  await AppGlobals.authCubit.restoreSession();
}

Future<void> signOut() => AppGlobals.authCubit.signOut();

extension HarnessTester on WidgetTester {
  Future<void> openApp(
    String path, {
    Object? extra,
    Size size = const Size(412, 915),
    ThemeMode theme = ThemeMode.light,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    _record();
    view.devicePixelRatio = 2;
    view.physicalSize = size * 2;
    platformDispatcher.textScaleFactorTestValue = textScale;
    // Endless loaders would keep the test busy.
    platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearAllTestValues);

    await AppGlobals.themeCubit.setThemeMode(theme);
    await AppGlobals.appSettingsCubit.setLocale(locale);
    router.go(path, extra: extra);
    await pumpWidget(
      RepaintBoundary(
        key: _boundary,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: AppGlobals.appSettingsCubit),
            BlocProvider.value(value: AppGlobals.themeCubit),
            BlocProvider.value(value: AppGlobals.appVersionCubit),
            BlocProvider.value(value: AppGlobals.authCubit),
            BlocProvider.value(value: AppGlobals.meCubit),
            BlocProvider.value(value: AppGlobals.libraryCubit),
          ],
          child: const BlobApp(),
        ),
      ),
    );
    await settle();
  }

  /// Lets requests, picture decoding and transitions finish.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await pump(const Duration(milliseconds: 120));
    }
  }

  /// Layout errors on the way to the next [shot], one line each.
  void _record() {
    final before = FlutterError.onError;
    if (_recording) return;
    _recording = true;
    _problems.clear();
    FlutterError.onError = (details) {
      final where = RegExp(r'lib/[^ ]+:\d+:\d+')
          .firstMatch('$details')
          ?.group(0);
      _seen.add('${details.exceptionAsString().split('\n').first} ($where)');
    };
    addTearDown(() {
      FlutterError.onError = before;
      _recording = false;
      expect(_problems, isEmpty, reason: _problems.join('\n'));
    });
  }

  /// Notes layout errors, and writes a picture when asked for.
  Future<void> shot(String name) async {
    _problems.addAll(_seen.map((e) => '$name: $e'));
    _seen.clear();
    if (_shots.isEmpty) return;
    await runAsync(() async {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory(_shots).createSync(recursive: true);
      File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}
