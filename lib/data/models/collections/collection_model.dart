import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'collection_model.g.dart';

@JsonSerializable(createToJson: false)
class CollectionModel extends Equatable {
  const CollectionModel({
    required this.id,
    this.name,
    this.slug,
    this.description,
    this.author,
    this.username,
    this.itemCount = 0,
    this.previewUrls = const [],
    this.tags = const [],
    this.items = const [],
    this.isOwner = false,
    this.favourited = false,
  });

  /// Server limit per collection.
  static const maxItems = 60;

  final String id;
  final String? name;
  final String? slug;
  final String? description;
  final String? author;
  final String? username;
  final int itemCount;
  final List<String> previewUrls;
  final List<String> tags;

  /// Detail only.
  @JsonKey(includeFromJson: false)
  final List<LibraryItem> items;
  final bool isOwner;
  final bool favourited;

  String get displayTitle => name?.isNotEmpty == true ? name! : (slug ?? id);

  factory CollectionModel.fromJson(Map<String, dynamic> json) {
    final previews = json['previewThumbUrls'];
    final base = _$CollectionModelFromJson({
      ...json,
      'id': ApiParse.asId(json['id']),
      'name': ApiParse.pickString(json, ['name', 'title']),
      'slug':
          ApiParse.pickString(json, ['slug']) ??
          ApiParse.slugFromHref(json['href']),
      'itemCount':
          ApiParse.asInt(json['itemCount'] ?? json['stickerCount']) ?? 0,
      'previewUrls': [
        if (previews is List)
          for (final url in previews) ?ApiParse.absoluteUrl('$url')
        else
          ?ApiParse.absoluteUrl(ApiParse.pickString(json, ['previewUrl'])),
      ],
      'tags': [for (final t in ApiParse.maps(json['tags'])) '${t['name']}'],
      'isOwner': json['isOwner'] == true,
      'favourited': json['favourited'] == true,
    });
    return base.copyWith(
      items: [
        for (final i in ApiParse.maps(json['items'])) LibraryItem.fromJson(i),
      ],
    );
  }

  CollectionModel copyWith({List<LibraryItem>? items, int? itemCount}) =>
      CollectionModel(
        id: id,
        name: name,
        slug: slug,
        description: description,
        author: author,
        username: username,
        itemCount: itemCount ?? this.itemCount,
        previewUrls: previewUrls,
        tags: tags,
        items: items ?? this.items,
        isOwner: isOwner,
        favourited: favourited,
      );

  @override
  List<Object?> get props => [
    id,
    name,
    slug,
    description,
    itemCount,
    previewUrls,
    tags,
    items,
    isOwner,
    favourited,
  ];
}
