import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'sticker_model.g.dart';

enum StickerType { image, gif, video }

abstract final class Moderation {
  static const draft = 'draft';
  static const pending = 'pending_review';
  static const approved = 'approved';
  static const needsEdit = 'needs_edit';
  static const rejected = 'rejected';
}

abstract final class Processing {
  static const processing = 'processing';
  static const ready = 'ready';
  static const failed = 'failed';
}

@JsonSerializable(createToJson: false)
class StickerMedia extends Equatable {
  const StickerMedia({
    required this.kind,
    this.url,
    this.status,
    this.mimeType,
    this.width,
    this.height,
    this.hasAudio = false,
  });

  final String kind;
  final String? url;
  final String? status;
  final String? mimeType;
  final int? width;
  final int? height;
  @JsonKey(defaultValue: false)
  final bool hasAudio;

  bool get isReady => url != null && (status == null || status == 'ready');

  factory StickerMedia.fromJson(Map<String, dynamic> json) =>
      _$StickerMediaFromJson({
        ...json,
        'url': ApiParse.absoluteUrl(json['url'] as String?),
      });

  @override
  List<Object?> get props => [kind, url, status];
}

@JsonSerializable(createToJson: false)
class StickerModel extends Equatable {
  const StickerModel({
    required this.id,
    this.title,
    this.slug,
    this.description,
    this.visibility,
    this.moderationStatus,
    this.moderationNote,
    this.processingStatus,
    this.type = StickerType.image,
    this.author,
    this.username,
    this.blobberId,
    this.blobberSlug,
    this.sourceUrl,
    this.categoryId,
    this.categoryName,
    this.categorySlug,
    this.tags = const [],
    this.media = const [],
    this.thumbnailUrl,
    this.likesCount,
    this.hasAudio = false,
    this.favourited = false,
    this.inCollection = false,
    this.canEdit,
    this.remixedFromSlug,
    this.remixedFromTitle,
  });

  final String id;
  final String? title;
  final String? slug;
  final String? description;

  /// `public` | `unlisted` | `private`
  final String? visibility;

  /// Review state. Separate from [processingStatus], which is about encoding.
  final String? moderationStatus;
  final String? moderationNote;
  final String? processingStatus;

  final StickerType type;
  final String? author;

  /// Uploader's username.
  final String? username;
  final String? blobberId;
  final String? blobberSlug;
  final String? sourceUrl;
  final String? categoryId;
  final String? categoryName;
  final String? categorySlug;
  final List<String> tags;
  final List<StickerMedia> media;
  final String? thumbnailUrl;
  final int? likesCount;
  final bool hasAudio;
  final bool favourited;
  final bool inCollection;

  /// Null until the server reports it.
  final bool? canEdit;

  /// The sticker this one was remixed from, when the user may open it.
  final String? remixedFromSlug;
  final String? remixedFromTitle;

  String get displayTitle => title?.isNotEmpty == true ? title! : (slug ?? id);

  bool get isPublic => visibility == null || visibility == 'public';

  /// The server only takes new compositions in these states.
  bool get isComposable =>
      moderationStatus == Moderation.approved ||
      moderationStatus == Moderation.needsEdit;

  String? mediaUrl(String kind) {
    for (final m in media) {
      if (m.kind == kind && m.isReady) return m.url;
    }
    return null;
  }

  /// Smallest ready still. Cards and pickers use this.
  String? get previewUrl =>
      thumbnailUrl ??
      mediaUrl('thumbnail') ??
      mediaUrl('chat') ??
      mediaUrl('image');

  factory StickerModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final parent = json['remixedFrom'];
    return _$StickerModelFromJson({
      ...json,
      'id': ApiParse.asId(json['id']),
      'title': ApiParse.pickString(json, ['title', 'name']),
      'slug':
          ApiParse.pickString(json, ['slug']) ??
          ApiParse.slugFromHref(json['href']),
      // List rows send `status` for the review state of the user's own items.
      'moderationStatus': json['moderationStatus'] ?? json['status'],
      'type': switch ('${json['type']}'.toUpperCase()) {
        'GIF' => 'gif',
        'VIDEO' => 'video',
        _ => 'image',
      },
      'author': ApiParse.pickString(json, ['author', 'blobberName']),
      'blobberId': ApiParse.pickString(json, ['blobberId']),
      'blobberSlug': ApiParse.slugFromHref(json['blobberHref']),
      'categoryId': category is Map ? ApiParse.asId(category['id']) : null,
      'categoryName': category is Map ? category['name'] : category,
      'categorySlug': category is Map ? category['slug'] : json['categorySlug'],
      'tags': [
        if (json['tags'] is List)
          for (final t in json['tags'] as List)
            t is Map ? '${t['name']}' : '$t',
      ],
      'media': ApiParse.maps(json['media']),
      'thumbnailUrl': ApiParse.absoluteUrl(
        ApiParse.pickString(json, ['thumbUrl', 'thumbnailUrl', 'previewUrl']),
      ),
      'likesCount': ApiParse.asInt(json['likesCount']),
      'hasAudio':
          json['hasAudio'] == true ||
          ApiParse.maps(json['media']).any((m) => m['hasAudio'] == true),
      'favourited': json['favourited'] == true,
      'inCollection': json['inCollection'] == true,
      'remixedFromSlug': parent is Map ? parent['slug'] : null,
      'remixedFromTitle': parent is Map ? parent['title'] : null,
    });
  }

  @override
  List<Object?> get props => [
    id,
    title,
    slug,
    description,
    visibility,
    moderationStatus,
    moderationNote,
    processingStatus,
    type,
    author,
    username,
    blobberId,
    sourceUrl,
    categoryId,
    tags,
    media,
    thumbnailUrl,
    likesCount,
    favourited,
    inCollection,
    canEdit,
    remixedFromSlug,
    remixedFromTitle,
  ];
}
