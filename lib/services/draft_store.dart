import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef RemixOf = ({String stickerId, String compositionId});

/// A finished design that hasn't reached the server.
class Draft {
  const Draft({
    required this.design,
    required this.form,
    this.uploaded = const {},
    this.remixOf,
  });

  final Design design;
  final StickerDetailsForm form;

  /// Document id → server id, for files that already arrived.
  final Map<String, String> uploaded;
  final RemixOf? remixOf;
}

/// Keeps the latest unsent sticker in one folder: `draft.json` and its files.
/// JSON is written last, so a folder without it was cut short and is ignored.
class DraftStore {
  DraftStore([this._root]);

  final Directory? _root;

  Future<Directory> _dir() async =>
      _root ??
      Directory(p.join((await getApplicationSupportDirectory()).path, 'draft'));

  Future<void> save(Draft draft, String owner) async {
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    Future<void> write(String name, List<int> bytes) =>
        File(p.join(dir.path, name)).writeAsBytes(bytes);

    final d = draft.design;
    await write('chat', d.chat);
    await write('thumbnail', d.thumbnail);
    await write('full', d.full);
    if (d.mask != null) await write('mask', d.mask!);
    for (final (i, f) in d.files.indexed) {
      await write('file_$i', await f.file.readAsBytes());
    }
    await _writeJson(dir, draft, owner);
  }

  /// Only the text part: details typed, files uploaded.
  Future<void> update(Draft draft, String owner) async {
    final dir = await _dir();
    if (await dir.exists()) await _writeJson(dir, draft, owner);
  }

  Future<void> _writeJson(Directory dir, Draft draft, String owner) async {
    final d = draft.design;
    final part = File(p.join(dir.path, 'draft.part'));
    await part.writeAsString(
      jsonEncode({
        'owner': owner,
        'document': d.document,
        'hasMask': d.mask != null,
        'files': [
          for (final f in d.files)
            {'id': f.id, 'role': f.role, 'width': f.width, 'height': f.height},
        ],
        'form': draft.form.toJson(),
        'uploaded': draft.uploaded,
        if (draft.remixOf case final r?)
          'remixOf': [r.stickerId, r.compositionId],
      }),
      flush: true,
    );
    await part.rename(p.join(dir.path, 'draft.json'));
  }

  /// Null when there is none, it belongs to another account, or can't be read.
  Future<Draft?> load(String owner) async {
    try {
      final dir = await _dir();
      final json = File(p.join(dir.path, 'draft.json'));
      if (!await json.exists()) return null;
      final map = jsonDecode(await json.readAsString()) as Map<String, dynamic>;
      if (map['owner'] != owner) return null;
      Future<Uint8List> read(String name) =>
          File(p.join(dir.path, name)).readAsBytes();
      final remix = map['remixOf'] as List?;
      return Draft(
        design: Design(
          document: map['document'] as Map<String, dynamic>,
          files: [
            for (final (i, f) in (map['files'] as List).indexed)
              DesignFile(
                id: f['id'] as String,
                role: f['role'] as String,
                width: f['width'] as int?,
                height: f['height'] as int?,
                file: XFile(p.join(dir.path, 'file_$i')),
              ),
          ],
          chat: await read('chat'),
          thumbnail: await read('thumbnail'),
          full: await read('full'),
          mask: map['hasMask'] == true ? await read('mask') : null,
        ),
        form: StickerDetailsForm.fromJson(map['form'] as Map<String, dynamic>),
        uploaded: Map<String, String>.from(map['uploaded'] as Map),
        remixOf: remix == null
            ? null
            : (
                stickerId: remix[0] as String,
                compositionId: remix[1] as String,
              ),
      );
    } catch (e) {
      appLog.warning('Unreadable draft: $e');
      return null;
    }
  }

  Future<void> clear() async {
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
