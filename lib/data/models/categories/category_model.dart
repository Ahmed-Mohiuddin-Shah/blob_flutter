import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/l10n/app_localizations.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'category_model.g.dart';

@JsonSerializable(createToJson: false)
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
  });

  final String id;
  final String name;
  final String slug;

  factory CategoryModel.fromJson(Map<String, dynamic> json) =>
      _$CategoryModelFromJson({...json, 'id': ApiParse.asId(json['id'])});

  /// Known categories are translated. Others keep the server's name.
  String label(AppLocalizations l10n) => labelOf(l10n, slug, name);

  static String labelOf(AppLocalizations l10n, String? slug, String? name) {
    final known = l10n.categoryLabel(slug ?? '');
    return known.isNotEmpty ? known : name ?? slug ?? '';
  }

  @override
  List<Object?> get props => [id, name, slug];
}
