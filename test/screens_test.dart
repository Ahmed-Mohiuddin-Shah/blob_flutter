import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

/// Opens every screen in the states people meet and fails on overflow or
/// exceptions. See `app_harness.dart` for writing pictures.
void main() {
  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    await signOut();
  });

  const tabs = ['stickers', 'blobbers', 'prints', 'collections', 'search'];

  testWidgets('tabs, light', (t) async {
    for (final tab in tabs) {
      await t.openApp('/$tab');
      await t.shot('light_$tab');
    }
  });

  testWidgets('tabs, dark', (t) async {
    for (final tab in tabs) {
      await t.openApp('/$tab', theme: ThemeMode.dark);
      await t.shot('dark_$tab');
    }
  });

  testWidgets('tabs, Urdu', (t) async {
    for (final tab in tabs) {
      await t.openApp('/$tab', locale: const Locale('ur'));
      await t.shot('ur_$tab');
    }
  });

  testWidgets('tabs, 200% text on a small phone', (t) async {
    for (final tab in tabs) {
      await t.openApp('/$tab', size: const Size(340, 640), textScale: 2);
      await t.shot('big_$tab');
    }
  });

  testWidgets('tabs, landscape', (t) async {
    for (final tab in tabs) {
      await t.openApp('/$tab', size: const Size(915, 412));
      await t.shot('wide_$tab');
    }
  });

  testWidgets('scrolled header', (t) async {
    await t.openApp('/stickers');
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -420));
    await t.settle();
    await t.shot('light_stickers_scrolled');
  });

  testWidgets('offline shows what to do', (t) async {
    api.on('GET /api/stickers', '', status: 0);
    await t.openApp('/stickers?category=animals');
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await t.shot('light_offline');
  });
}
