import 'dart:io';

import 'package:blob_flutter/configs/routes/router.dart';
import 'package:blob_flutter/data/local/app_database.dart';
import 'package:blob_flutter/logic/whatsapp_export/whatsapp_pack_cubit.dart';
import 'package:blob_flutter/presentation/whatsapp/clip_trimmer.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_api.dart';

typedef Sent = Map<Object?, Object?>;

void main() {
  late AppDatabase db;
  late List<Sent> sent;

  /// What WhatsApp answers. Null is "added".
  String? answer;

  Map<String, Object?> sticker(int id, [String type = 'IMAGE', int? ms]) => {
    'subjectType': 'sticker',
    'id': '$id',
    'title': 'Sticker $id',
    'slug': 's$id',
    'type': type,
    'thumbUrl': '/api/stickers/$id/media/thumbnail',
    'hasAudio': type == 'VIDEO',
    'durationMs': ms,
  };
  Map<String, Object?> print(int id) => {
    'subjectType': 'sticker_sheet',
    'id': '$id',
    'title': 'Sheet $id',
    'slug': 'p$id',
    'type': 'SHEET',
  };

  final png = File('test/fixtures/sticker.png').readAsBytesSync();
  void collection(List<Map<String, Object?>> items, {bool owner = true}) {
    api.on('GET /api/collections/cats', {
      'id': '7',
      'name': 'Cats',
      'slug': 'cats',
      'isOwner': owner,
      'items': items,
    });
    for (final i in items) {
      final base = 'GET /api/stickers/${i['id']}';
      api
        ..on('$base/media/image', png)
        ..on(
          'GET https://blob.test/api/stickers/${i['id']}/media/thumbnail',
          png,
        );
      final clip = i['type'] == 'VIDEO' || i['type'] == 'GIF';
      final ms = i['durationMs'] as int?;
      final length = !clip || ms == null || ms > 10000 ? 10.0 : ms / 1000;
      final q = '?start=0.0&length=${length.toStringAsFixed(1)}';
      api.on('$base/whatsapp/animation$q', Uint8List.fromList([1]));
      if (i['hasAudio'] == true) {
        api.on('$base/whatsapp/sound$q', Uint8List.fromList([2]));
      }
    }
  }

  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    await signOut();
    appDatabase = db = AppDatabase(NativeDatabase.memory());
    sent = [];
    answer = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('whatsapp_stickers_exporter'),
          (call) async {
            if (call.method == 'filesInUse') return <String>[];
            sent.add(call.arguments as Sent);
            if (answer != null) {
              throw PlatformException(code: answer!, message: answer);
            }
            return null;
          },
        );
  });

  Future<WhatsappPackCubit> open() async {
    final cubit = WhatsappPackCubit('cats', db);
    await cubit.load();
    return cubit;
  }

  List<Map<Object?, Object?>> files(Sent s) =>
      (s['stickers']! as List).cast<Map<Object?, Object?>>();
  File file(Object? uri) => File((uri! as String).replaceFirst('file://', ''));

  test('stills stay stills, and prints are left out', () async {
    collection([sticker(1), print(9), sticker(2), sticker(3)]);
    final cubit = await open();
    expect(cubit.state.leftOut, 1);
    expect(cubit.state.picked.length, 3);
    await cubit.send();
    expect(cubit.state.phase, PackPhase.added);
    expect(sent.single['identifier'], 'blob_c7');
    expect(sent.single['name'], 'Cats');
    expect(sent.single['animatedStickerPack'], false);
    expect(files(sent.single).map((f) => f['sound']), [null, null, null]);
    expect(
      file(files(sent.single).first['image']).lengthSync(),
      greaterThan(99),
    );
  });

  test('one clip makes the whole pack animated, with sound', () async {
    collection([
      sticker(1),
      sticker(2, 'VIDEO', 14000),
      sticker(3, 'GIF', 1500),
    ]);
    final cubit = await open();
    await cubit.send();
    expect(cubit.state.phase, PackPhase.added);
    expect(sent.single['identifier'], 'blob_c7_a');
    expect(sent.single['animatedStickerPack'], true);
    final f = files(sent.single);
    expect(f.map((e) => e['sound'] != null), [false, true, false]);
    for (final e in f) {
      expect(file(e['image']).readAsBytesSync(), [1]);
      // WhatsApp's limit for a name, with the path folded into it.
      expect((e['image']! as String).split('/').last.length, lessThan(60));
    }
  });

  test('a video the server finds silent goes without sound', () async {
    collection([sticker(1), sticker(2), sticker(3, 'VIDEO', 2000)]);
    api.routes.removeWhere((k, _) => k.contains('/sound'));
    final cubit = await open();
    await cubit.send();
    expect(cubit.state.phase, PackPhase.added);
    expect(files(sent.single).last['sound'], isNull);
  });

  test('a retry only fetches what failed', () async {
    collection([sticker(1), sticker(2), sticker(3, 'GIF', 1000)]);
    const bad = 'GET /api/stickers/2/whatsapp/animation?start=0.0&length=10.0';
    final good = api.routes[bad]!;
    api.on(bad, {'error': 'Could not convert'}, status: 502);
    final cubit = await open();
    await cubit.send();
    expect(sent, isEmpty);
    expect(cubit.state.problem, PackProblem.stickers);
    expect(cubit.state.failed, 1);
    api.routes[bad] = good;
    api.requests.clear();
    await cubit.send();
    expect(cubit.state.phase, PackPhase.added);
    expect(api.requests.where((r) => r.path.contains('/animation')).length, 1);
  });

  test('a cancelled pack is not remembered', () async {
    collection([sticker(1), sticker(2), sticker(3)]);
    answer = 'cancelled';
    final cubit = await open();
    await cubit.send();
    expect(cubit.state.phase, PackPhase.ready);
    expect(cubit.state.problem, isNull);
    expect(cubit.state.sent, isNull);
    expect((await open()).state.sent, isNull);
  });

  test('a changed collection updates the same pack', () async {
    collection([
      sticker(1),
      sticker(2, 'VIDEO', 14000),
      sticker(3),
      sticker(4),
    ]);
    final first = await open();
    first
      ..toggle(first.state.items.last)
      ..rename('My cats');
    await first.send();
    expect(first.state.isUpdate, isFalse);

    collection([
      sticker(1),
      sticker(2, 'VIDEO', 14000),
      sticker(3),
      sticker(4),
      sticker(5),
    ]);
    // WhatsApp says this for a pack it has.
    answer = 'already_added';
    final again = await open();
    expect(again.state.name, 'My cats');
    expect(again.state.picked.map((i) => i.sticker.id), ['1', '2', '3', '5']);
    expect(again.state.isUpdate, isTrue);
    await again.send();
    expect(sent.last['identifier'], sent.first['identifier']);
    expect(again.state.isUpdate, isFalse);
    expect((await open()).state.isUpdate, isFalse);
    final now = files(sent.last).map((f) => file(f['image'])).toList();
    expect(now.every((f) => f.existsSync()), isTrue);
    // The files of the first version are gone.
    expect(
      files(sent.first).any((f) => file(f['image']).existsSync()),
      isFalse,
    );
    expect(await db.select(db.whatsappPackDrafts).get(), hasLength(1));
  });

  test('the first 30 are picked, and a 31st has to wait', () async {
    collection([for (var i = 1; i <= 34; i++) sticker(i)]);
    final cubit = await open();
    expect(cubit.state.picked.length, 30);
    expect(cubit.toggle(cubit.state.items.last), isFalse);
    expect(cubit.toggle(cubit.state.items.first), isTrue);
    expect(cubit.toggle(cubit.state.items.last), isTrue);
    expect(cubit.state.picked.length, 30);
  });

  test('trimming stays within ten seconds and the clip', () {
    RangeValues trim(double a, double b, double c, double d, double total) =>
        limitTrim(RangeValues(a, b), RangeValues(c, d), total);
    // The moved handle pulls the other one along.
    expect(trim(0, 10, 0, 12, 14), const RangeValues(2, 12));
    expect(trim(4, 14, 1, 14, 14), const RangeValues(1, 11));
    // Never shorter than half a second.
    expect(trim(0, 10, 9.9, 10, 14), const RangeValues(9.9, 10.4));
    expect(trim(0, 10, 0, .1, 14), const RangeValues(0, .5));
    expect(trim(13, 14, 14, 14, 14), const RangeValues(13.5, 14));
    // A clip shorter than that is taken whole.
    expect(trim(0, .3, .2, .3, .3), const RangeValues(0, .3));
  });

  test('packs from the last version survive the update', () async {
    final old = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('''
          CREATE TABLE whatsapp_pack_drafts (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            identifier TEXT NOT NULL, name TEXT NOT NULL,
            publisher TEXT NOT NULL, tray_path TEXT NULL,
            animated INTEGER NOT NULL DEFAULT 0 CHECK (animated IN (0, 1)),
            updated_at INTEGER NOT NULL
              DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
          CREATE TABLE whatsapp_pack_stickers (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            pack_id INTEGER NOT NULL REFERENCES whatsapp_pack_drafts (id),
            sticker_id TEXT NOT NULL, local_path TEXT NOT NULL,
            emoji TEXT NOT NULL DEFAULT '🙂',
            sort_order INTEGER NOT NULL DEFAULT 0);
          INSERT INTO whatsapp_pack_drafts (identifier, name, publisher)
            VALUES ('blob_1', 'Old', 'BLOB');
          INSERT INTO whatsapp_pack_stickers (pack_id, sticker_id, local_path)
            VALUES (1, '5', '/a.webp');
          PRAGMA user_version = 1;
        '''),
      ),
    );
    final pack = await old.select(old.whatsappPackDrafts).getSingle();
    expect((pack.name, pack.collectionId), ('Old', null));
    final row = await old.select(old.whatsappPackStickers).getSingle();
    expect(
      (row.localPath, row.soundPath, row.included),
      ('/a.webp', null, true),
    );
    expect(
      await old
          .customSelect('SELECT ?', variables: [Variable.withInt(1)])
          .get(),
      hasLength(1),
    );
    await old.close();
  });

  testWidgets('too few stickers says how many are missing', (t) async {
    collection([sticker(1), print(9), print(8)]);
    await t.openApp('/collections/cats/whatsapp');
    expect(find.text('2 more stickers needed'), findsOneWidget);
    expect(find.textContaining('2 prints are left out'), findsOneWidget);
    await t.shot('wa_too_few');
    await t.tap(find.text('Browse stickers'));
    await t.settle();
    expect(router.state.uri.path, '/stickers');
  });

  for (final (name, locale, theme, scale) in [
    ('en', const Locale('en'), ThemeMode.light, 1.0),
    ('ur', const Locale('ur'), ThemeMode.dark, 2.0),
  ]) {
    testWidgets('pack and trim, $name', (t) async {
      collection([
        sticker(1),
        print(9),
        sticker(2, 'GIF', 14000),
        sticker(3, 'VIDEO', 4200),
        sticker(4),
      ]);
      api.on('GET https://blob.test/api/stickers/2/media/gif', png);
      await t.openApp(
        '/collections/cats/whatsapp',
        locale: locale,
        theme: theme,
        textScale: scale,
        size: scale == 1 ? const Size(412, 915) : const Size(340, 640),
      );
      await t.shot('wa_pack_$name');
      final trim = find.bySemanticsLabel(
        name == 'en' ? 'Trim Sticker 2' : 'Sticker 2 کاٹیں',
      );
      await t.scrollUntilVisible(
        trim,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(trim);
      await t.settle();
      await t.tap(trim);
      await t.settle();
      expect(find.byType(RangeSlider), findsOneWidget);
      await t.shot('wa_trim_$name');
    });
  }

  testWidgets('a sticker goes through a collection into a pack', (t) async {
    final list = FakeApi.fixture('collections') as Map;
    api
      ..on('GET /api/collections', {
        'items': [
          {...(list['items'] as List).first as Map, 'slug': 'cats'},
        ],
      })
      ..on('POST /api/collections/cats/stickers', {'ok': true});
    collection([sticker(37), sticker(2), sticker(3)]);
    await t.runAsync(() => signInAs('member'));
    await t.openApp('/stickers/37');
    final row = find.text('Add to a WhatsApp pack');
    await t.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(row);
    await t.settle();
    await t.tap(row);
    await t.settle();
    await t.shot('wa_choose_collection');
    await t.tap(
      find
          .text(
            '${((list['items'] as List).first as Map)['name'] ?? ((list['items'] as List).first as Map)['title']}',
          )
          .last,
    );
    await t.settle();
    expect(router.state.uri.path, '/collections/cats/whatsapp');
    expect(find.text('Add 3 to WhatsApp'), findsOneWidget);
  });

  testWidgets('Profile lists my collections, each one a WhatsApp pack', (
    t,
  ) async {
    final list = FakeApi.fixture('collections') as Map;
    api.on('GET /api/collections', {
      'items': [
        {
          ...(list['items'] as List).first as Map,
          'slug': 'cats',
          'name': 'Cats',
        },
      ],
    });
    collection([sticker(37), sticker(2), sticker(3)]);
    await t.runAsync(() => signInAs('member'));
    await t.openApp('/profile');
    expect(find.text('WhatsApp packs'), findsNothing);
    final row = find.text('Collections').first;
    await t.ensureVisible(row);
    await t.settle();
    await t.shot('my_collections_profile');
    await t.tap(row);
    await t.settle();
    expect(
      find.text('Your collections are WhatsApp sticker packs too'),
      findsOneWidget,
    );
    await t.shot('my_collections');

    await t.tap(find.bySemanticsLabel(RegExp('^WhatsApp pack, ')));
    await t.settle();
    expect(router.state.uri.path, '/collections/cats/whatsapp');
    router.pop();
    await t.settle();

    await t.tap(find.bySemanticsLabel(RegExp(r', \d+ items?$')).first);
    await t.settle();
    expect(router.state.uri.path, '/collections/cats');
    // The pack is one tap away from the collection too.
    expect(find.text('WhatsApp pack'), findsOneWidget);
  });
}
