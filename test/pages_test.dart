import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fake_api.dart';

/// Like `screens_test.dart`, for the pages behind the tabs.
void main() {
  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    await signOut();
  });

  void details() {
    final sticker = FakeApi.fixture('stickers_37') as Map<String, dynamic>;
    final list = FakeApi.fixture('stickers')['items'] as List;
    api
      ..on('GET /api/stickers/38', {
        ...sticker,
        'id': '38',
        'moderationStatus': 'needs_edit',
        'moderationNote': 'Please credit the artist.',
        'canEdit': true,
      })
      ..on('GET /api/collections/admin-collection', {
        ...(FakeApi.fixture('collections')['items'] as List).first as Map,
        'isOwner': true,
        'items': [
          for (final s in list.take(5))
            {...s as Map, 'subjectType': 'sticker', 'subjectId': s['id']},
        ],
      })
      ..on('GET /api/sheets/7', {
        ...(FakeApi.fixture('sheets')['items'] as List).first as Map,
        'stickers': list.take(2).toList(),
      })
      ..on('GET /api/packs/5', {
        ...(FakeApi.fixture('packs')['items'] as List).first as Map,
        'sheets': (FakeApi.fixture('sheets')['items'] as List).take(3).toList(),
      })
      ..on('GET /api/blobbers/10', {
        'id': '10',
        'displayName': 'offsceambledegg',
        'slug': 'offsceambledegg',
        'description': 'I draw cats that are tired.',
        'showStickers': true,
        'showCollections': true,
        'showStickerSheets': true,
        'socialLinks': [
          {'linkType': 'instagram', 'handle': '@egg', 'url': 'https://a.b'},
          {'linkType': 'merch', 'handle': 'Shop', 'url': 'https://c.d'},
        ],
      })
      ..on('GET /api/blobbers/10/stickers', {'items': list.take(4).toList()})
      ..on('GET /api/favourites', {
        'items': [
          for (final s in list.take(6))
            {...s as Map, 'subjectType': 'sticker', 'subjectId': s['id']},
        ],
      })
      ..on('GET /api/blobbers/me', {
        'id': '10',
        'live': {'displayName': 'Test Member', 'socialLinks': <Object>[]},
        'pendingRequest': null,
      });
  }

  const guestPages = {
    'sticker': '/stickers/37',
    'collection': '/collections/admin-collection',
    'sheet': '/prints/sheets/7',
    'pack': '/prints/packs/5',
    'blobber': '/blobbers/id/10',
    'about': '/about',
    'profile_guest': '/profile',
    'settings_guest': '/profile/settings',
    'not_found': '/stickers/999',
    'whatsapp': '/collections/admin-collection/whatsapp',
  };
  const memberPages = {
    'sticker_needs_edit': '/stickers/38',
    'sticker_edit': '/stickers/38/edit',
    'claim': '/stickers/37/claim',
    'profile': '/profile',
    'settings': '/profile/settings',
    'uploads': '/profile/uploads',
    'whatsapp_packs': '/whatsapp-export',
    'favourites': '/profile/favourites',
    'my_prints': '/profile/prints',
    'my_blobber': '/profile/blobber',
    'link_blobber': '/profile/blobber/associate',
    'collection_new': '/collections/new',
    'sheet_new': '/prints/sheets/new',
    'pack_new': '/prints/packs/new',
    'upload': '/upload',
    'remix_missing': '/stickers/37/remix',
  };

  for (final MapEntry(key: name, value: pages) in {
    'guest': guestPages,
    'member': memberPages,
  }.entries) {
    testWidgets('$name pages', (t) async {
      details();
      if (name == 'member') await t.runAsync(() => signInAs('member'));
      for (final MapEntry(key: page, value: path) in pages.entries) {
        await t.openApp(path);
        await t.shot('page_$page');
      }
    });

    testWidgets('$name pages, dark, Urdu, 200% text', (t) async {
      details();
      if (name == 'member') await t.runAsync(() => signInAs('member'));
      for (final MapEntry(key: page, value: path) in pages.entries) {
        await t.openApp(
          path,
          size: const Size(340, 640),
          theme: ThemeMode.dark,
          locale: const Locale('ur'),
          textScale: 2,
        );
        await t.shot('hard_$page');
      }
    });
  }
}
