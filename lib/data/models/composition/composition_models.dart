import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;

enum MediaType { image, gif, video }

/// Limits of the server's `lib/stickers.ts`.
abstract final class MediaLimits {
  static const image = 2 * 1024 * 1024;
  static const gif = 3 * 1024 * 1024;
  static const video = 12 * 1024 * 1024;
  static const videoDuration = Duration(seconds: 20);

  static int of(MediaType type) => switch (type) {
    MediaType.image => image,
    MediaType.gif => gif,
    MediaType.video => video,
  };
}

/// One file of a design: the main picture, an added picture or a mask.
class DesignFile {
  const DesignFile({
    required this.id,
    required this.file,
    this.role = 'primary',
    this.width,
    this.height,
  });

  /// The id used in the document. Numeric once the server has the file.
  final String id;
  final XFile file;
  final String role;
  final int? width;
  final int? height;

  bool get isStored => _numeric.hasMatch(id);
  static final _numeric = RegExp(r'^\d+$');
}

/// What the editor hands back.
class Design {
  const Design({
    required this.document,
    required this.files,
    required this.chat,
    required this.thumbnail,
    required this.full,
    this.mask,
  });

  final Map<String, dynamic> document;
  final List<DesignFile> files;

  /// Stills the server shows until its own encodes are ready.
  final Uint8List chat;
  final Uint8List thumbnail;
  final Uint8List full;
  final Uint8List? mask;
}

/// A design loaded from the server, to change or to remix.
typedef StoredDesign = ({Map<String, dynamic> document, String compositionId});

/// Points [document] at new asset ids. Ids without an entry stay.
Map<String, dynamic> remapAssets(
  Map<String, dynamic> document,
  Map<String, String> ids,
) => {
  ...document,
  'objects': [
    for (final o in document['objects'] as List? ?? const [])
      if (o is Map)
        {
          ...o.cast<String, dynamic>(),
          for (final key in const ['asset_id', 'mask_asset_id'])
            key: ?ids[o[key]],
        }
      else
        o,
  ],
};
