import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:blob_flutter/data/models/composition/composition_models.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:mime/mime.dart';

class MediaTooBig implements Exception {
  const MediaTooBig(this.type);

  final MediaType type;
}

class MediaUnsupported implements Exception {
  const MediaUnsupported();
}

/// Brings picked media within the server's limits. Pictures are made smaller;
/// GIFs and videos that are too big are refused.
abstract final class MediaPrepare {
  static const _keep = {'image/png', 'image/jpeg', 'image/webp'};
  static const _maxSide = 2048;

  static Future<XFile> prepare(XFile file) async {
    final size = await file.length();
    final head = await file.openRead(0, 32).expand((b) => b).toList();
    final mime = lookupMimeType(file.name, headerBytes: head) ?? file.mimeType;
    if (mime == 'image/gif') return _checked(file, size, MediaType.gif);
    if (mime == 'video/mp4') return _checked(file, size, MediaType.video);
    if (mime == null || !mime.startsWith('image/')) {
      throw const MediaUnsupported();
    }
    if (_keep.contains(mime) && size <= MediaLimits.image) return file;
    return XFile.fromData(await shrink(await file.readAsBytes()));
  }

  static XFile _checked(XFile file, int size, MediaType type) =>
      size > MediaLimits.of(type) ? throw MediaTooBig(type) : file;

  /// Decoded by the platform, which also reads HEIC, then encoded off the UI
  /// thread as JPEG, or PNG when it has transparent parts.
  static Future<Uint8List> shrink(Uint8List source) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final scale = math.min(
      1.0,
      _maxSide / math.max(descriptor.width, descriptor.height),
    );
    final codec = await descriptor.instantiateCodec(
      targetWidth: (descriptor.width * scale).round(),
      targetHeight: (descriptor.height * scale).round(),
    );
    final image = (await codec.getNextFrame()).image;
    final pixels = (await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    ))!;
    final (width, height) = (image.width, image.height);
    image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    final out = await Isolate.run(() => _encode(pixels, width, height));
    if (out == null) throw const MediaTooBig(MediaType.image);
    return out;
  }

  static Uint8List? _encode(ByteData pixels, int width, int height) {
    var image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: pixels.buffer,
      numChannels: 4,
    );
    final clear = image.any((p) => p.a < 250);
    for (var i = 0; i < 6; i++) {
      final out = clear
          ? img.encodePng(image, level: 9)
          : img.encodeJpg(image, quality: 90 - i * 8);
      if (out.length <= MediaLimits.image) return out;
      if (clear) {
        image = img.copyResize(
          image,
          width: (image.width * .75).round(),
          interpolation: img.Interpolation.average,
        );
      }
    }
    return null;
  }
}
