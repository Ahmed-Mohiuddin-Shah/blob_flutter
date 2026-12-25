// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sticker_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StickerMedia _$StickerMediaFromJson(Map<String, dynamic> json) => StickerMedia(
  kind: json['kind'] as String,
  url: json['url'] as String?,
  status: json['status'] as String?,
  mimeType: json['mimeType'] as String?,
  width: (json['width'] as num?)?.toInt(),
  height: (json['height'] as num?)?.toInt(),
  hasAudio: json['hasAudio'] as bool? ?? false,
);

StickerModel _$StickerModelFromJson(Map<String, dynamic> json) => StickerModel(
  id: json['id'] as String,
  title: json['title'] as String?,
  slug: json['slug'] as String?,
  description: json['description'] as String?,
  visibility: json['visibility'] as String?,
  moderationStatus: json['moderationStatus'] as String?,
  moderationNote: json['moderationNote'] as String?,
  processingStatus: json['processingStatus'] as String?,
  type:
      $enumDecodeNullable(_$StickerTypeEnumMap, json['type']) ??
      StickerType.image,
  author: json['author'] as String?,
  username: json['username'] as String?,
  blobberId: json['blobberId'] as String?,
  blobberSlug: json['blobberSlug'] as String?,
  sourceUrl: json['sourceUrl'] as String?,
  categoryId: json['categoryId'] as String?,
  categoryName: json['categoryName'] as String?,
  categorySlug: json['categorySlug'] as String?,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  media:
      (json['media'] as List<dynamic>?)
          ?.map((e) => StickerMedia.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  thumbnailUrl: json['thumbnailUrl'] as String?,
  likesCount: (json['likesCount'] as num?)?.toInt(),
  hasAudio: json['hasAudio'] as bool? ?? false,
  favourited: json['favourited'] as bool? ?? false,
  inCollection: json['inCollection'] as bool? ?? false,
  canEdit: json['canEdit'] as bool?,
  remixedFromSlug: json['remixedFromSlug'] as String?,
  remixedFromTitle: json['remixedFromTitle'] as String?,
);

const _$StickerTypeEnumMap = {
  StickerType.image: 'image',
  StickerType.gif: 'gif',
  StickerType.video: 'video',
};
