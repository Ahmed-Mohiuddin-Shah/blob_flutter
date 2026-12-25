import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:equatable/equatable.dart';

/// A row of a mixed list: favourites, collection contents, search hits.
class LibraryItem extends Equatable {
  const LibraryItem({
    required this.type,
    required this.id,
    this.title = '',
    this.slug,
    this.author,
    this.thumbUrl,
    this.stickerType = StickerType.image,
    this.hasAudio = false,
    this.count,
    this.durationMs,
  });

  final SubjectType type;

  /// Id of the sticker, collection, sheet or pack itself.
  final String id;
  final String title;
  final String? slug;
  final String? author;
  final String? thumbUrl;
  final StickerType stickerType;
  final bool hasAudio;
  final int? count;

  /// Collection contents: length of a GIF or video, when the server knows it.
  final int? durationMs;

  /// Favourites and collection items: `subjectType` + `subjectId`.
  factory LibraryItem.fromJson(Map<String, dynamic> json) => LibraryItem._of(
    SubjectType.parse(json['subjectType']),
    ApiParse.asId(json['subjectId'] ?? json['id']),
    json,
  );

  /// Print search hits use ids like `sheet-7` and `pack-2`.
  factory LibraryItem.fromPrintHit(Map<String, dynamic> json) {
    final raw = ApiParse.asId(json['id']);
    final isPack = json['kind'] == 'pack' || raw.startsWith('pack');
    return LibraryItem._of(
      isPack ? SubjectType.pack : SubjectType.sheet,
      raw.replaceFirst(RegExp(r'^(sheet|pack)[-:]'), ''),
      json,
    );
  }

  factory LibraryItem._of(
    SubjectType type,
    String id,
    Map<String, dynamic> json,
  ) => LibraryItem(
    type: type,
    id: id,
    title: ApiParse.pickString(json, ['title', 'name']) ?? '',
    slug:
        ApiParse.pickString(json, ['slug']) ??
        ApiParse.slugFromHref(json['href']),
    author: ApiParse.pickString(json, ['author', 'blobber']),
    thumbUrl: ApiParse.absoluteUrl(
      ApiParse.pickString(json, ['thumbUrl', 'previewUrl']),
    ),
    stickerType: switch ('${json['type'] ?? json['mediaKind']}'.toUpperCase()) {
      'GIF' => StickerType.gif,
      'VIDEO' => StickerType.video,
      _ => StickerType.image,
    },
    hasAudio: json['hasAudio'] == true,
    count: ApiParse.asInt(json['stickerCount'] ?? json['itemCount']),
    durationMs: ApiParse.asInt(json['durationMs']),
  );

  StickerModel toSticker() => StickerModel(
    id: id,
    title: title,
    slug: slug,
    author: author,
    thumbnailUrl: thumbUrl,
    type: stickerType,
    hasAudio: hasAudio,
  );

  @override
  List<Object?> get props => [type, id, title, slug, thumbUrl, count];
}
