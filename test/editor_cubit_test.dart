import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/logic/editor/editor_cubit.dart';
import 'package:blob_flutter/services/draft_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import 'support/app_harness.dart';
import 'support/fake_api.dart';

final _png = File('test/fixtures/sticker.png').readAsBytesSync();

DesignFile _file(String id, [String role = 'primary']) => DesignFile(
  id: id,
  role: role,
  width: 640,
  height: 480,
  file: XFile.fromData(_png, mimeType: 'image/png'),
);

Design _design({String main = 'local-a', String mask = 'local-b'}) => Design(
  document: {
    'version': 1,
    'objects': [
      {'id': 'o1', 'kind': 'image', 'asset_id': main, 'mask_asset_id': mask},
      {'id': 'o2', 'kind': 'text', 'text': 'hi'},
    ],
  },
  files: [_file(main), _file(mask, 'mask')],
  chat: _png,
  thumbnail: _png,
  full: _png,
  mask: Uint8List.fromList(_png),
);

const _form = StickerDetailsForm(title: ' Tired cat ', tags: ['cat', 'sleep']);

void main() {
  late Directory dir;
  late DraftStore drafts;

  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    dir = Directory.systemTemp.createTempSync('draft_test');
    drafts = DraftStore(Directory('${dir.path}/draft'));
    var next = 100;
    api.routes['POST /api/assets'] = (_) =>
        (status: 200, body: {'ok': true, 'id': '${next++}', 'kind': 'image'});
    api.on('POST /api/stickers', {'ok': true, 'id': '9', 'slug': 'tired-cat'});
  });
  tearDown(() => dir.deleteSync(recursive: true));

  EditorCubit open(EditorMode mode) => EditorCubit(
    mode: mode,
    owner: '1',
    idOrSlug: mode == EditorMode.create ? null : '37',
    drafts: drafts,
  );

  List<dynamic> sentObjects(String route) =>
      (jsonDecode(fieldsOf(api.last(route))['document']!) as Map)['objects']
          as List;

  test('new sticker: files first, then a document with their ids', () async {
    final cubit = open(EditorMode.create);
    await cubit.start();
    expect(cubit.state.step, EditorStep.pick);
    await cubit.finish(_design(), _form);
    await cubit.send(_form);

    expect(cubit.state.step, EditorStep.done);
    expect(cubit.state.resultSlug, 'tired-cat');
    expect(api.all('POST /api/assets'), hasLength(2));
    expect(fieldsOf(api.all('POST /api/assets').first), {
      'width': '640',
      'height': '480',
    });
    final object = sentObjects('POST /api/stickers').first as Map;
    expect((object['asset_id'], object['mask_asset_id']), ('100', '101'));

    final fields = fieldsOf(api.last('POST /api/stickers'))..remove('document');
    expect(fields, {
      'title': 'Tired cat',
      'description': '',
      'visibility': 'public',
      'categoryId': '',
      'tags': 'cat,sleep',
      'attributionMode': 'self',
    });
    expect(filesOf(api.last('POST /api/stickers')), {
      'chat',
      'thumbnail',
      'full',
      'mask',
    });
    expect(await drafts.load('1'), isNull, reason: 'sent, so no draft');
  });

  test('a retry sends only what is missing', () async {
    final good = api.routes['POST /api/assets']!;
    var calls = 0;
    api.routes['POST /api/assets'] = (r) =>
        ++calls == 2 ? (status: 0, body: '') : good(r);
    final cubit = open(EditorMode.create);
    await cubit.start();
    await cubit.finish(_design(), _form);
    await cubit.send(_form);
    expect(cubit.state.step, EditorStep.finish);
    expect(cubit.state.error, isNotNull);
    expect(api.all('POST /api/stickers'), isEmpty);

    // Also after the app was closed.
    final later = open(EditorMode.create);
    await later.start();
    expect(later.state.draft!.form, _form);
    later.resumeDraft();
    await later.send(_form);
    expect(later.state.step, EditorStep.done);
    expect(calls, 3);
    final object = sentObjects('POST /api/stickers').first as Map;
    expect((object['asset_id'], object['mask_asset_id']), ('100', '101'));
  });

  test('drafts stay with their account', () async {
    await drafts.save(Draft(design: _design(), form: _form), '1');
    expect(await drafts.load('2'), isNull);
    final back = (await drafts.load('1'))!;
    expect(back.design.document, _design().document);
    expect(await back.design.files.last.file.readAsBytes(), _png);
    expect(back.design.mask, _png);
  });

  for (final mode in [EditorMode.compose, EditorMode.remix]) {
    test('$mode never opens the editor without a design', () async {
      final cubit = open(mode);
      await cubit.start();
      expect(cubit.state.step, EditorStep.failed);
      expect(cubit.canGoBackToEditor, isFalse);
    });
  }

  test('compose saves a new version and leaves stored files alone', () async {
    final stored = _design(main: '50');
    api
      ..on('GET /api/stickers/37/composition', {
        'document': stored.document,
        'revision': 1,
        'compositionId': '7',
      })
      ..on('POST /api/stickers/37/composition', {'ok': true});
    final cubit = open(EditorMode.compose);
    await cubit.start();
    expect(cubit.state.step, EditorStep.edit);
    await cubit.finish(stored, _form);
    await cubit.send(_form);
    expect(cubit.state.step, EditorStep.done);
    expect(api.all('POST /api/assets'), hasLength(1));
    final object =
        sentObjects('POST /api/stickers/37/composition').first as Map;
    expect((object['asset_id'], object['mask_asset_id']), ('50', '100'));
    expect(api.all('POST /api/stickers'), isEmpty);
  });

  test('a remix names its parent', () async {
    api.on('GET /api/stickers/37/remix-source', {
      'document': _design(main: '50').document,
      'compositionId': '7',
      'title': 'x',
    });
    final cubit = open(EditorMode.remix);
    await cubit.start();
    expect(cubit.state.step, EditorStep.edit);
    await cubit.finish(_design(main: '50'), _form);
    await cubit.send(_form);
    final fields = fieldsOf(api.last('POST /api/stickers'));
    expect(fields['remixedFromStickerId'], '37');
    expect(fields['parentCompositionId'], '7');
  });

  test('credit fields', () {
    Map<String, String> credit(StickerDetailsForm f) => {
      for (final MapEntry(:key, :value) in f.toFields().entries)
        if ({
          'attributionMode',
          'blobberId',
          'blobberDisplayName',
          'sourceUrl',
        }.contains(key))
          key: value,
    };
    expect(credit(_form.creditTo(id: '5', name: 'Egg')), {
      'attributionMode': 'other',
      'blobberId': '5',
      'sourceUrl': '',
    });
    expect(credit(_form.creditTo(name: ' New one ')), {
      'attributionMode': 'other',
      'blobberDisplayName': 'New one',
      'sourceUrl': '',
    });
    expect(credit(_form.copyWith(credit: Credit.none)), {
      'attributionMode': 'none',
    });
    expect(_form.creditTo(name: '').isComplete, isFalse);
  });
}
