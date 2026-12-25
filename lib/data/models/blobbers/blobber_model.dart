import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'blobber_model.g.dart';

enum SocialLinkType { youtube, instagram, internet, merch, other }

@JsonSerializable()
class SocialLink extends Equatable {
  const SocialLink({required this.linkType, this.handle = '', this.url = ''});

  @JsonKey(unknownEnumValue: SocialLinkType.other)
  final SocialLinkType linkType;
  final String handle;
  final String url;

  factory SocialLink.fromJson(Map<String, dynamic> json) =>
      _$SocialLinkFromJson(json);
  Map<String, dynamic> toJson() => _$SocialLinkToJson(this);

  @override
  List<Object?> get props => [linkType, handle, url];
}

/// The part of a blobber its owner edits. Sent whole on every save.
@JsonSerializable(explicitToJson: true)
class BlobberProfile extends Equatable {
  const BlobberProfile({
    this.displayName = '',
    this.description,
    this.bannerGlassObjectId,
    this.avatarGlassObjectId,
    this.showStickers = true,
    this.showCollections = true,
    this.showStickerSheets = true,
    this.socialLinks = const [],
  });

  final String displayName;
  final String? description;
  final String? bannerGlassObjectId;
  final String? avatarGlassObjectId;
  final bool showStickers;
  final bool showCollections;
  final bool showStickerSheets;
  final List<SocialLink> socialLinks;

  static String? _media(String? id) => id == null || id.isEmpty
      ? null
      : ApiParse.absoluteUrl('/api/glass/objects/$id');

  String? get bannerUrl => _media(bannerGlassObjectId);
  String? get avatarUrl => _media(avatarGlassObjectId);

  factory BlobberProfile.fromJson(Map<String, dynamic> json) =>
      _$BlobberProfileFromJson(json);
  Map<String, dynamic> toJson() => _$BlobberProfileToJson(this);

  BlobberProfile copyWith({
    String? displayName,
    String? description,
    String? Function()? bannerGlassObjectId,
    String? Function()? avatarGlassObjectId,
    bool? showStickers,
    bool? showCollections,
    bool? showStickerSheets,
    List<SocialLink>? socialLinks,
  }) => BlobberProfile(
    displayName: displayName ?? this.displayName,
    description: description ?? this.description,
    bannerGlassObjectId: bannerGlassObjectId == null
        ? this.bannerGlassObjectId
        : bannerGlassObjectId(),
    avatarGlassObjectId: avatarGlassObjectId == null
        ? this.avatarGlassObjectId
        : avatarGlassObjectId(),
    showStickers: showStickers ?? this.showStickers,
    showCollections: showCollections ?? this.showCollections,
    showStickerSheets: showStickerSheets ?? this.showStickerSheets,
    socialLinks: socialLinks ?? this.socialLinks,
  );

  @override
  List<Object?> get props => [
    displayName,
    description,
    bannerGlassObjectId,
    avatarGlassObjectId,
    showStickers,
    showCollections,
    showStickerSheets,
    socialLinks,
  ];
}

@JsonSerializable(createToJson: false)
class BlobberModel extends Equatable {
  const BlobberModel({
    required this.id,
    this.slug,
    this.username,
    this.linked = false,
    this.profile = const BlobberProfile(),
    this.previewUrl,
    this.stickers = const [],
  });

  final String id;
  final String? slug;
  final String? username;

  /// A member account owns this blobber.
  final bool linked;
  @JsonKey(includeFromJson: false)
  final BlobberProfile profile;

  /// Search hits carry the finished address of the picture instead of its id.
  @JsonKey(includeFromJson: false)
  final String? previewUrl;

  /// Directory rows carry a few recent stickers.
  @JsonKey(includeFromJson: false)
  final List<LibraryItem> stickers;

  /// The picture they uploaded, if any.
  String? get avatarUrl => profile.avatarUrl ?? previewUrl;

  String get displayTitle => profile.displayName.isNotEmpty
      ? profile.displayName
      : (username ?? slug ?? id);

  factory BlobberModel.fromJson(Map<String, dynamic> json) {
    final base = _$BlobberModelFromJson({
      ...json,
      'id': ApiParse.asId(json['id']),
      'slug':
          ApiParse.pickString(json, ['slug']) ??
          ApiParse.slugFromHref(json['href']),
      'linked': json['linked'] == true,
    });
    return BlobberModel(
      id: base.id,
      slug: base.slug,
      username: base.username,
      linked: base.linked,
      profile: BlobberProfile.fromJson({
        ...json,
        'displayName':
            ApiParse.pickString(json, ['displayName', 'name', 'title']) ?? '',
      }),
      previewUrl: ApiParse.absoluteUrl(
        ApiParse.pickString(json, ['previewUrl']),
      ),
      stickers: [
        for (final s in ApiParse.maps(json['stickers']))
          LibraryItem.fromJson(s),
      ],
    );
  }

  @override
  List<Object?> get props => [
    id,
    slug,
    username,
    linked,
    profile,
    previewUrl,
    stickers,
  ];
}

/// `GET /api/blobbers/me`: what is live, and an edit waiting for review.
class MyBlobber extends Equatable {
  const MyBlobber({
    required this.id,
    required this.live,
    this.pendingStatus,
    this.pendingNote,
    this.proposed,
  });

  final String id;
  final BlobberProfile live;
  final String? pendingStatus;
  final String? pendingNote;
  final BlobberProfile? proposed;

  /// The form continues from a waiting edit, not from what is live.
  BlobberProfile get editable => proposed ?? live;

  factory MyBlobber.fromJson(Map<String, dynamic> json) {
    final request = json['pendingRequest'];
    final proposed = request is Map ? request['proposedPayload'] : null;
    return MyBlobber(
      id: ApiParse.asId(json['id']),
      live: BlobberProfile.fromJson(
        Map<String, dynamic>.from(json['live'] as Map),
      ),
      pendingStatus: request is Map ? request['status'] as String? : null,
      pendingNote: request is Map ? request['adminNote'] as String? : null,
      proposed: proposed is Map
          ? BlobberProfile.fromJson(Map<String, dynamic>.from(proposed))
          : null,
    );
  }

  @override
  List<Object?> get props => [id, live, pendingStatus, pendingNote, proposed];
}
