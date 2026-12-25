import 'dart:io';

import 'package:blob_editor/blob_editor.dart' show BlobEditor, PrintLayout;
import 'package:blob_flutter/configs/routes/router.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/presentation/editor/editor_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'support/app_harness.dart';
import 'support/fake_api.dart';

final _png = File('test/fixtures/sticker.png').readAsBytesSync();

class _Gallery extends ImagePickerPlatform with MockPlatformInterfaceMixin {
  @override
  Future<List<XFile>> getMedia({required MediaOptions options}) async => [
    XFile.fromData(_png, mimeType: 'image/png'),
  ];
}

/// The screens around the editor, once with a stand-in and once with the real
/// package.
void main() {
  setUpAll(bootHarness);
  setUp(() async {
    installApi();
    ImagePickerPlatform.instance = _Gallery();
    api
      ..on('POST /api/assets', {'ok': true, 'id': '100', 'kind': 'image'})
      ..on('POST /api/stickers', {'ok': true, 'id': '37', 'slug': '37'});
  });
  tearDown(() => EditorSurface.testBuilder = null);

  Future<void> openPicked(WidgetTester t) async {
    await t.runAsync(() => signInAs('member'));
    await t.openApp('/upload');
    await t.tap(find.text('Choose from phone'));
    await t.settle();
  }

  testWidgets('pick, edit, details, send', (t) async {
    EditorSurface.testBuilder = (s) => Center(
      child: TextButton(
        onPressed: () => s.onDesign(
          Design(
            document: {
              'objects': [
                {'id': 'a', 'kind': 'image', 'asset_id': 'local'},
              ],
            },
            files: [DesignFile(id: 'local', file: s.source!)],
            chat: _png,
            thumbnail: _png,
            full: _png,
          ),
        ),
        child: const Text('fake next'),
      ),
    );
    await openPicked(t);
    await t.tap(find.text('fake next'));
    await t.settle();
    await t.shot('editor_finish');

    await t.tap(find.text('Send for review'), warnIfMissed: false);
    await t.settle();
    expect(api.all('POST /api/assets'), isEmpty, reason: 'needs a title');

    await t.enterText(find.byType(TextField).first, 'Tired cat');
    await t.settle();
    await t.tap(find.text('Send for review'));
    await t.settle();
    expect(fieldsOf(api.last('POST /api/stickers'))['title'], 'Tired cat');
    expect(find.text('Rest is Productive'), findsWidgets);
  });

  testWidgets('leaving the editor asks first', (t) async {
    EditorSurface.testBuilder = (s) =>
        TextButton(onPressed: s.onCancel, child: const Text('fake back'));
    await openPicked(t);
    await t.tap(find.text('fake back'));
    await t.settle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.shot('editor_discard');
    await t.tap(find.text('Discard'));
    await t.settle();
    expect(find.text('Choose from phone'), findsOneWidget);
  });

  testWidgets('the real editor opens a picture and exports it', (t) async {
    await openPicked(t);
    await t.settle();
    expect(find.byType(BlobEditor), findsOneWidget);
    await t.shot('editor_real');
    await t.tap(find.bySemanticsLabel('Next'));
    await t.settle();
    await t.settle();
    expect(find.text('Send for review'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, 'Tired cat');
    await t.settle();
    await t.tap(find.text('Send for review'));
    await t.settle();
    final sent = api.last('POST /api/stickers');
    expect(filesOf(sent), containsAll(['chat', 'thumbnail', 'full']));
    expect(fieldsOf(sent)['document'], contains('"asset_id":"100"'));
  });

  testWidgets('the real sheet layout opens, exports and creates', (t) async {
    await t.runAsync(() => signInAs('member'));
    api.on('POST /api/sheets', {'ok': true, 'id': '7'});
    await t.openApp('/prints/sheets/new');
    await t.tap(find.bySemanticsLabel(RegExp('Rest is Productive')).first);
    await t.settle();
    await t.tap(find.textContaining('Arrange'));
    await t.settle();
    expect(find.byType(PrintLayout), findsOneWidget);
    await t.shot('sheet_layout');

    await t.tap(find.bySemanticsLabel('Add Rest is Productive'));
    await t.settle();
    await t.tap(find.bySemanticsLabel('Back'));
    await t.settle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.settle();
    await t.tap(find.bySemanticsLabel('Next'));
    await t.settle();
    await t.settle();
    await t.shot('sheet_name');
    await t.enterText(find.byType(TextField).first, 'Tired cats');
    await t.settle();
    await t.tap(find.text('Create sheet'));
    await t.settle();
    final sent = api.last('POST /api/sheets').data as Map;
    expect(sent['name'], 'Tired cats');
    expect(sent['stickerIds'], ['37']);
    expect(sent['acknowledgeNonPublic'], isFalse);
    expect((sent['document'] as Map)['items'], hasLength(1));
    expect(router.state.uri.path, '/prints/sheets/7');
  });
}
