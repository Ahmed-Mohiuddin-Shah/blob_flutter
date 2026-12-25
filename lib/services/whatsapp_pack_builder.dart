import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:dio/dio.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:whatsapp_stickers_exporter/whatsapp_stickers_exporter.dart';

/// The part of a clip that goes into the pack, in seconds.
typedef Clip = ({double start, double length});

/// Files of one sticker, ready for WhatsApp.
typedef PackFile = ({String image, String? sound});

/// Turns stickers into files WhatsApp accepts and hands them over. The limits
/// are WhatsApp's: github.com/WhatsApp/stickers.
abstract final class WhatsappPackBuilder {
  static const minStickers = 3;
  static const maxStickers = 30;
  static const maxNameLength = 128;
  static const maxSeconds = 10.0;
  static const minSeconds = .5;
  static const side = 512;
  static const traySide = 96;
  static const maxBytes = 100 * 1024;
  static const maxTrayBytes = 50 * 1024;

  /// Folder of one pack. WhatsApp reads the files later, whenever it shows the
  /// pack, so this must not be a temporary directory.
  static Future<Directory> _dir(String identifier) async => Directory(
    p.join(
      (await getApplicationSupportDirectory()).path,
      'whatsapp',
      identifier,
    ),
  ).create(recursive: true);

  /// Deletes files of [identifier] that neither [keep] nor WhatsApp needs.
  static Future<void> cleanUp(String identifier, Set<String> keep) async {
    final inUse = await WhatsappStickersExporter.filesInUse();
    await for (final f in (await _dir(identifier)).list()) {
      if (!keep.contains(f.path) && !inUse.contains(f.path)) await f.delete();
    }
  }

  /// [revision] is part of every file name: WhatsApp only fetches what has a
  /// new name, and a retry finds what is already done.
  static Future<PackFile> prepare({
    required String identifier,
    required String revision,
    required String stickerId,
    required bool animated,
    required Clip clip,
    required bool withSound,
  }) async {
    final dir = await _dir(identifier);
    if (!animated) {
      final image = await _once(
        p.join(dir.path, '${revision}_$stickerId.webp'),
        () async {
          final source = await _get('/api/stickers/$stickerId/media/image');
          return Isolate.run(() => encodeSticker(source!));
        },
      );
      return (image: image!, sound: null);
    }
    final start = clip.start.toStringAsFixed(1);
    final length = clip.length.toStringAsFixed(1);
    final name = p.join(dir.path, '${revision}_${stickerId}_${start}_$length');
    Future<Uint8List?> fetch(String part, {bool optional = false}) => _get(
      '/api/stickers/$stickerId/whatsapp/$part?start=$start&length=$length',
      optional: optional,
    );
    return (
      image: (await _once('$name.webp', () => fetch('animation')))!,
      sound: withSound
          ? await _once('$name.opus', () => fetch('sound', optional: true))
          : null,
    );
  }

  static Future<String> prepareTray({
    required String identifier,
    required String revision,
    required String stickerId,
    required String? pictureUrl,
  }) async {
    final path = p.join(
      (await _dir(identifier)).path,
      '${revision}_${stickerId}_tray.png',
    );
    return (await _once(path, () async {
      final source = await _get(
        pictureUrl ?? '/api/stickers/$stickerId/media/image',
      );
      return Isolate.run(() => encodeTray(source!));
    }))!;
  }

  /// Null when [make] has nothing. A file with its final name is complete.
  static Future<String?> _once(
    String path,
    Future<Uint8List?> Function() make,
  ) async {
    if (await File(path).exists()) return path;
    final bytes = await make();
    if (bytes == null) return null;
    final partial = await File('$path.tmp').writeAsBytes(bytes);
    await partial.rename(path);
    return path;
  }

  static const _waits = [3, 6, 12, 20];

  /// The server converts a few clips at a time and says so when it is busy.
  /// With [optional], a missing file is null.
  static Future<Uint8List?> _get(String url, {bool optional = false}) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final res = await ApiManager.instance.dio.get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: ApiManager.longTimeout,
          ),
        );
        return Uint8List.fromList(res.data!);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 404 && optional) return null;
        if (status != 503 || attempt == _waits.length) rethrow;
        await Future<void>.delayed(Duration(seconds: _waits[attempt]));
      }
    }
  }

  static Future<void> send({
    required String identifier,
    required String name,
    required String tray,
    required bool animated,
    required List<PackFile> files,
  }) => WhatsappStickersExporter().addStickerPack(
    identifier,
    name,
    'BLOB',
    WhatsappStickerImage.fromFile(tray).path,
    null,
    null,
    null,
    animated,
    [
      // WhatsApp asks for at least one emoji per sticker.
      for (final f in files)
        WhatsappSticker(f.image, sound: f.sound, emojis: const ['🙂']),
    ],
  );

  /// Centred on a transparent square, so nothing is stretched.
  static img.Image _square(Uint8List source, int side, int margin) {
    final decoded = img.decodeImage(source);
    if (decoded == null) throw const FormatException('Not a picture');
    final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
    final room = side - margin * 2;
    final scale = room / math.max(rgba.width, rgba.height);
    final fitted = img.copyResize(
      rgba,
      width: math.max(1, (rgba.width * scale).round()),
      height: math.max(1, (rgba.height * scale).round()),
      interpolation: img.Interpolation.average,
    );
    return img.compositeImage(
      img.Image(width: side, height: side, numChannels: 4),
      fitted,
      center: true,
      blend: img.BlendMode.direct,
    );
  }

  static Uint8List encodeSticker(Uint8List source) {
    final square = _square(source, side, 16);
    late Uint8List out;
    for (final quality in const [90, 75, 55, 35, 15]) {
      out = img.encodeWebP(
        square,
        lossless: false,
        quality: quality,
        exact: false,
        alphaQuality: math.max(quality, 50),
      );
      if (out.length <= maxBytes) return out;
    }
    throw const FormatException('Picture too detailed for WhatsApp');
  }

  static Uint8List encodeTray(Uint8List source) {
    final square = _square(source, traySide, 4);
    final png = img.encodePng(square, level: 9);
    if (png.length <= maxTrayBytes) return png;
    return img.encodePng(img.copyResize(square, width: 48), level: 9);
  }
}
