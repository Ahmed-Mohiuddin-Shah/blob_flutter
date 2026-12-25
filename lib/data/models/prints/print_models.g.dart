// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'print_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PrintModel _$PrintModelFromJson(Map<String, dynamic> json) => PrintModel(
  id: json['id'] as String,
  name: json['name'] as String?,
  slug: json['slug'] as String?,
  description: json['description'] as String?,
  status: json['status'] as String?,
  errorMessage: json['errorMessage'] as String?,
  author: json['author'] as String?,
  username: json['username'] as String?,
  count: (json['count'] as num?)?.toInt(),
  previewUrl: json['previewUrl'] as String?,
  favourited: json['favourited'] as bool? ?? false,
  inCollection: json['inCollection'] as bool? ?? false,
);
