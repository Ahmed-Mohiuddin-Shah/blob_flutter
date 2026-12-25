import 'package:blob_flutter/data/models/stickers/sticker_model.dart';
import 'package:equatable/equatable.dart';

enum StickerVisibility { public, unlisted, private }

/// Who gets the credit. Names are the API's `attributionMode`.
enum Credit { self, other, none }

/// Everything about a sticker except its picture. Used by upload and edit.
class StickerDetailsForm extends Equatable {
  const StickerDetailsForm({
    this.title = '',
    this.description = '',
    this.visibility = StickerVisibility.public,
    this.categoryId,
    this.tags = const [],
    this.credit = Credit.self,
    this.blobberId,
    this.blobberName,
    this.sourceUrl = '',
  });

  factory StickerDetailsForm.fromSticker(
    StickerModel s, {
    required Credit credit,
  }) => StickerDetailsForm(
    title: s.title ?? '',
    description: s.description ?? '',
    visibility: StickerVisibility.values.firstWhere(
      (v) => v.name == s.visibility,
      orElse: () => StickerVisibility.public,
    ),
    categoryId: s.categoryId,
    tags: s.tags,
    credit: credit,
    blobberId: s.blobberId,
    blobberName: s.author,
    sourceUrl: s.sourceUrl ?? '',
  );

  static const maxTitle = 200;

  final String title;
  final String description;
  final StickerVisibility visibility;
  final String? categoryId;
  final List<String> tags;
  final Credit credit;

  /// Credited blobber when someone else made it. A name without an id makes a
  /// new blobber.
  final String? blobberId;
  final String? blobberName;
  final String sourceUrl;

  bool get hasTitle => title.trim().isNotEmpty;
  bool get hasCredit =>
      credit != Credit.other ||
      blobberId != null ||
      (blobberName?.trim() ?? '').isNotEmpty;
  bool get isComplete => hasTitle && hasCredit;

  /// Field names shared by `POST /api/stickers` and `PATCH /api/stickers/{id}`.
  Map<String, String> toFields() => {
    'title': title.trim(),
    'description': description.trim(),
    'visibility': visibility.name,
    'categoryId': categoryId ?? '',
    'tags': tags.join(','),
    'attributionMode': credit.name,
    if (credit == Credit.other) ...{
      if (blobberId != null)
        'blobberId': blobberId!
      else
        'blobberDisplayName': (blobberName ?? '').trim(),
      'sourceUrl': sourceUrl.trim(),
    },
  };

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'visibility': visibility.name,
    'categoryId': categoryId,
    'tags': tags,
    'credit': credit.name,
    'blobberId': blobberId,
    'blobberName': blobberName,
    'sourceUrl': sourceUrl,
  };

  factory StickerDetailsForm.fromJson(Map<String, dynamic> json) =>
      StickerDetailsForm(
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        visibility:
            StickerVisibility.values.asNameMap()[json['visibility']] ??
            StickerVisibility.public,
        categoryId: json['categoryId'] as String?,
        tags: [for (final t in json['tags'] as List? ?? const []) '$t'],
        credit: Credit.values.asNameMap()[json['credit']] ?? Credit.self,
        blobberId: json['blobberId'] as String?,
        blobberName: json['blobberName'] as String?,
        sourceUrl: json['sourceUrl'] as String? ?? '',
      );

  StickerDetailsForm copyWith({
    String? title,
    String? description,
    StickerVisibility? visibility,
    String? Function()? categoryId,
    List<String>? tags,
    Credit? credit,
    String? sourceUrl,
  }) => StickerDetailsForm(
    title: title ?? this.title,
    description: description ?? this.description,
    visibility: visibility ?? this.visibility,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    tags: tags ?? this.tags,
    credit: credit ?? this.credit,
    blobberId: blobberId,
    blobberName: blobberName,
    sourceUrl: sourceUrl ?? this.sourceUrl,
  );

  StickerDetailsForm creditTo({String? id, String? name}) => StickerDetailsForm(
    title: title,
    description: description,
    visibility: visibility,
    categoryId: categoryId,
    tags: tags,
    credit: Credit.other,
    blobberId: id,
    blobberName: name,
    sourceUrl: sourceUrl,
  );

  @override
  List<Object?> get props => [
    title,
    description,
    visibility,
    categoryId,
    tags,
    credit,
    blobberId,
    blobberName,
    sourceUrl,
  ];
}
