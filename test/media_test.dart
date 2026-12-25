import 'dart:math';
import 'dart:typed_data';

import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:blob_flutter/services/media_prepare.dart';
import 'package:blob_flutter/services/whatsapp_pack_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart' show XFile;

/// Noise, the hardest thing to compress.
img.Image _noise(int width, int height, {bool alpha = false}) {
  final random = Random(1);
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (final p in image) {
    p.setRgba(
      random.nextInt(256),
      random.nextInt(256),
      random.nextInt(256),
      alpha && p.x < width / 2 ? 0 : 255,
    );
  }
  return image;
}

Uint8List _padded(List<int> head, int length) =>
    Uint8List(length)..setAll(0, head);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final gif = 'GIF89a'.codeUnits;
  final mp4 = [0, 0, 0, 24, ...'ftypmp42'.codeUnits];

  group('MediaPrepare', () {
    test('small pictures are untouched', () async {
      final file = XFile.fromData(img.encodePng(_noise(20, 20)));
      expect(await MediaPrepare.prepare(file), same(file));
    });

    test('large pictures get under the limit and keep their shape', () async {
      final source = img.encodePng(_noise(1100, 700));
      expect(source.length, greaterThan(MediaLimits.image));
      final out = await (await MediaPrepare.prepare(XFile.fromData(source)))
          .readAsBytes();
      expect(out.length, lessThanOrEqualTo(MediaLimits.image));
      final image = img.decodeImage(out)!;
      expect(image.width / image.height, closeTo(1100 / 700, .02));
    });

    test('transparency survives', () async {
      final out = await (await MediaPrepare.prepare(
        XFile.fromData(img.encodePng(_noise(1400, 900, alpha: true))),
      )).readAsBytes();
      expect(out.length, lessThanOrEqualTo(MediaLimits.image));
      expect(img.decodeImage(out)!.getPixel(2, 2).a, 0);
    });

    test('big GIFs and videos are refused, others pass', () async {
      Future<XFile> prepare(List<int> head, int size) =>
          MediaPrepare.prepare(XFile.fromData(_padded(head, size)));
      Matcher tooBig(MediaType type) =>
          throwsA(isA<MediaTooBig>().having((e) => e.type, 'type', type));
      await prepare(gif, MediaLimits.gif);
      await prepare(mp4, MediaLimits.video);
      await expectLater(
        prepare(gif, MediaLimits.gif + 1),
        tooBig(MediaType.gif),
      );
      await expectLater(
        prepare(mp4, MediaLimits.video + 1),
        tooBig(MediaType.video),
      );
      await expectLater(
        prepare('%PDF-1.7'.codeUnits, 100),
        throwsA(isA<MediaUnsupported>()),
      );
    });
  });

  group('WhatsApp files', () {
    test('stickers are 512 squares of at most 100 KB, not stretched', () {
      final out = WhatsappPackBuilder.encodeSticker(
        img.encodePng(_noise(600, 300)),
      );
      expect(out.length, lessThanOrEqualTo(WhatsappPackBuilder.maxBytes));
      final image = img.decodeWebP(out)!;
      expect((image.width, image.height), (512, 512));
      expect(image.getPixel(256, 60).a, 0, reason: 'empty above a wide one');
      expect(image.getPixel(256, 256).a, 255);
    });

    test('the tray icon is small enough', () {
      final out = WhatsappPackBuilder.encodeTray(
        img.encodePng(_noise(500, 500)),
      );
      expect(out.length, lessThanOrEqualTo(WhatsappPackBuilder.maxTrayBytes));
      final image = img.decodePng(out)!;
      expect((image.width, image.height), (96, 96));
    });
  });
}
