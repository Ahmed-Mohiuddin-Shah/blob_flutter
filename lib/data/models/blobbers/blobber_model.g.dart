// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'blobber_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SocialLink _$SocialLinkFromJson(Map<String, dynamic> json) => SocialLink(
  linkType: $enumDecode(
    _$SocialLinkTypeEnumMap,
    json['linkType'],
    unknownValue: SocialLinkType.other,
  ),
  handle: json['handle'] as String? ?? '',
  url: json['url'] as String? ?? '',
);

Map<String, dynamic> _$SocialLinkToJson(SocialLink instance) =>
    <String, dynamic>{
      'linkType': _$SocialLinkTypeEnumMap[instance.linkType]!,
      'handle': instance.handle,
      'url': instance.url,
    };

const _$SocialLinkTypeEnumMap = {
  SocialLinkType.youtube: 'youtube',
  SocialLinkType.instagram: 'instagram',
  SocialLinkType.internet: 'internet',
  SocialLinkType.merch: 'merch',
  SocialLinkType.other: 'other',
};

BlobberProfile _$BlobberProfileFromJson(Map<String, dynamic> json) =>
    BlobberProfile(
      displayName: json['displayName'] as String? ?? '',
      description: json['description'] as String?,
      bannerGlassObjectId: json['bannerGlassObjectId'] as String?,
      avatarGlassObjectId: json['avatarGlassObjectId'] as String?,
      showStickers: json['showStickers'] as bool? ?? true,
      showCollections: json['showCollections'] as bool? ?? true,
      showStickerSheets: json['showStickerSheets'] as bool? ?? true,
      socialLinks:
          (json['socialLinks'] as List<dynamic>?)
              ?.map((e) => SocialLink.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$BlobberProfileToJson(BlobberProfile instance) =>
    <String, dynamic>{
      'displayName': instance.displayName,
      'description': instance.description,
      'bannerGlassObjectId': instance.bannerGlassObjectId,
      'avatarGlassObjectId': instance.avatarGlassObjectId,
      'showStickers': instance.showStickers,
      'showCollections': instance.showCollections,
      'showStickerSheets': instance.showStickerSheets,
      'socialLinks': instance.socialLinks.map((e) => e.toJson()).toList(),
    };

BlobberModel _$BlobberModelFromJson(Map<String, dynamic> json) => BlobberModel(
  id: json['id'] as String,
  slug: json['slug'] as String?,
  username: json['username'] as String?,
  linked: json['linked'] as bool? ?? false,
);
