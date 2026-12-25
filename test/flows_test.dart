import 'package:blob_flutter/configs/routes/router.dart';
import 'package:blob_flutter/presentation/widgets/blob_motion.dart';
import 'package:blob_flutter/presentation/widgets/choices.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_api.dart';

/// Moving around: nothing typed, picked or scrolled to gets lost.
void main() {
  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    await signOut();
  });

  Finder button(String label) => find.bySemanticsLabel(label);

  testWidgets('tabs keep their place, and stickers still open', (t) async {
    await t.openApp('/stickers');
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -500));
    await t.settle();
    final position = t
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CustomScrollView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    final before = position.pixels;
    expect(before, greaterThan(100));
    for (final tab in ['Blobbers', 'Prints', 'Collections', 'Search']) {
      await t.tap(find.text(tab).last);
      await t.settle();
    }
    await t.tap(find.text('Stickers').last);
    await t.settle();
    expect(position.pixels, before);

    router.push('/stickers/37');
    await t.settle();
    expect(button('Send'), findsOneWidget);
    await t.shot('page_sticker_guest');
    await t.tap(find.text('#CAT'));
    await t.settle();
    expect(router.state.uri.toString(), '/browse/search?q=CAT');
    await t.shot('page_browse_tag');
    await t.tap(button('Back').last);
    await t.settle();
    expect(button('Send'), findsOneWidget);
  });

  testWidgets('pulling down refreshes, and the filter blob follows a tap', (
    t,
  ) async {
    await t.openApp('/stickers');
    final pull = await t.startGesture(const Offset(200, 300));
    for (var i = 0; i < 12; i++) {
      await pull.moveBy(const Offset(0, 25));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(LiquidRefresh), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(LiquidRefresh).first,
        matching: find.byType(LiquidLayer),
      ),
      findsWidgets,
    );
    await t.shot('pull');
    await pull.up();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(BlobSpinner), findsOneWidget);
    await t.settle();
    expect(find.byType(BlobSpinner), findsNothing);

    LiquidMarker marker() => t.widget(
      find
          .descendant(
            of: find.byType(PillRow<String?>).first,
            matching: find.byType(LiquidMarker),
          )
          .first,
    );
    final before = marker().target!;
    final pills = find.byType(BlobPill);
    await t.tap(pills.at(1));
    await t.settle();
    expect(marker().target!.left, greaterThan(before.left));
    await t.shot('pills');
  });

  testWidgets('the clock and status icons are readable', (t) async {
    await t.openApp('/stickers', theme: ThemeMode.dark);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await t.openApp('/stickers');
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('Back asks before dropping what was typed', (t) async {
    await t.runAsync(() => signInAs('member'));
    await t.openApp('/profile');
    router.push('/collections/new');
    await t.settle();
    expect(find.text('Still needed: Name'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Cats');
    await t.settle();
    expect(find.textContaining('Still needed'), findsNothing);
    await t.tap(button('Back').last);
    await t.settle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.settle();
    expect(find.text('Cats'), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.settle();
    await t.tap(find.text('Discard'));
    await t.settle();
    expect(router.state.uri.path, '/profile');
  });

  testWidgets('removing from a collection can be undone', (t) async {
    final first =
        (FakeApi.fixture('collections')['items'] as List).first as Map;
    final sticker = (FakeApi.fixture('stickers')['items'] as List).first as Map;
    final item = {
      ...sticker,
      'subjectType': 'sticker',
      'subjectId': sticker['id'],
    };
    api
      ..on('GET /api/collections/mine', {
        ...first,
        'isOwner': true,
        'items': [item],
      })
      ..on('DELETE /api/collections/mine/stickers/${sticker['id']}', {
        'ok': true,
      })
      ..on('POST /api/collections/mine/stickers', {'ok': true});
    await t.runAsync(() => signInAs('member'));
    await t.openApp('/collections/mine');
    await t.scrollUntilVisible(
      button('Remove ${sticker['title']}'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(button('Remove ${sticker['title']}'));
    await t.settle();
    await t.tap(button('Remove ${sticker['title']}'));
    await t.settle();
    expect(button('Remove ${sticker['title']}'), findsNothing);
    await t.tap(find.text('Undo'));
    await t.settle();
    expect(api.last('POST /api/collections/mine/stickers').data, {
      'subjectType': 'sticker',
      'subjectId': '${sticker['id']}',
    });
    expect(button('Remove ${sticker['title']}'), findsOneWidget);
  });
}
