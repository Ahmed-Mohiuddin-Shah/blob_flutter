import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'print_models.g.dart';

enum PrintKind {
  sheet('sheets', SubjectType.sheet),
  pack('packs', SubjectType.pack);

  const PrintKind(this.path, this.subject);

  /// Segment in `/api/{path}` and `/prints/{path}/{slug}`.
  final String path;
  final SubjectType subject;
}

/// A sticker sheet, or a pack of sheets. The API gives both the same fields.
@JsonSerializable(createToJson: false)
class PrintModel extends Equatable {
  const PrintModel({
    required this.id,
    this.kind = PrintKind.sheet,
    this.name,
    this.slug,
    this.description,
    this.status,
    this.errorMessage,
    this.author,
    this.username,
    this.count,
    this.previewUrl,
    this.favourited = false,
    this.inCollection = false,
    this.stickers = const [],
    this.sheets = const [],
  });

  static const minSheetStickers = 1;
  static const maxSheetStickers = 20;
  static const minPackSheets = 2;

  final String id;
  @JsonKey(includeFromJson: false)
  final PrintKind kind;
  final String? name;
  final String? slug;
  final String? description;

  /// `pending` | `processing` | `ready` | `failed`
  final String? status;
  final String? errorMessage;
  final String? author;
  final String? username;

  /// Stickers on a sheet, sheets in a pack.
  final int? count;
  final String? previewUrl;
  final bool favourited;
  final bool inCollection;

  /// Sheet detail only.
  @JsonKey(includeFromJson: false)
  final List<LibraryItem> stickers;

  /// Pack detail only.
  @JsonKey(includeFromJson: false)
  final List<PrintModel> sheets;

  String get displayTitle => name?.isNotEmpty == true ? name! : (slug ?? id);
  bool get isReady => status == null || status == 'ready';
  bool get isFailed => status == 'failed';

  String mediaUrl(String format) =>
      ApiParse.absoluteUrl('/api/${kind.path}/$id/media/$format')!;

  factory PrintModel.fromJson(PrintKind kind, Map<String, dynamic> json) {
    final stickers = ApiParse.maps(json['stickers']);
    final sheets = ApiParse.maps(json['sheets']);
    final base = _$PrintModelFromJson({
      ...json,
      'id': ApiParse.asId(json['id']),
      'name': ApiParse.pickString(json, ['name', 'title']),
      'slug':
          ApiParse.pickString(json, ['slug']) ??
          ApiParse.slugFromHref(json['href']),
      'count':
          ApiParse.asInt(json['stickerCount'] ?? json['sheetCount']) ??
          (kind == PrintKind.sheet
              ? (stickers.isEmpty ? null : stickers.length)
              : (sheets.isEmpty ? null : sheets.length)),
      'previewUrl': ApiParse.absoluteUrl(
        ApiParse.pickString(json, ['previewUrl', 'thumbUrl']),
      ),
      'favourited': json['favourited'] == true,
      'inCollection': json['inCollection'] == true,
    });
    return PrintModel(
      kind: kind,
      id: base.id,
      name: base.name,
      slug: base.slug,
      description: base.description,
      status: base.status,
      errorMessage: base.errorMessage,
      author: base.author,
      username: base.username,
      count: base.count,
      previewUrl: base.previewUrl,
      favourited: base.favourited,
      inCollection: base.inCollection,
      stickers: [for (final s in stickers) LibraryItem.fromJson(s)],
      sheets: [for (final s in sheets) PrintModel.fromJson(PrintKind.sheet, s)],
    );
  }

  @override
  List<Object?> get props => [
    id,
    kind,
    name,
    status,
    count,
    previewUrl,
    favourited,
    inCollection,
    stickers,
    sheets,
  ];
}
