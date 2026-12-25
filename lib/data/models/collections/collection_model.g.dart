// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collection_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CollectionModel _$CollectionModelFromJson(Map<String, dynamic> json) =>
    CollectionModel(
      id: json['id'] as String,
      name: json['name'] as String?,
      slug: json['slug'] as String?,
      description: json['description'] as String?,
      author: json['author'] as String?,
      username: json['username'] as String?,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      previewUrls:
          (json['previewUrls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const [],
      isOwner: json['isOwner'] as bool? ?? false,
      favourited: json['favourited'] as bool? ?? false,
    );
