import 'dart:convert';
import 'dart:typed_data';

import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:equatable/equatable.dart';

enum SearchScope { all, stickers, collections, prints, blobbers }

class SearchMedia extends Equatable {
  const SearchMedia({required this.bytes, required this.mime});

  /// Server limit for a picture sent with a search.
  static const maxBytes = 8 * 1024 * 1024;

  final Uint8List bytes;
  final String mime;

  String get base64Data => base64Encode(bytes);

  @override
  List<Object?> get props => [bytes.length, mime];
}

class SearchResults extends Equatable {
  const SearchResults({
    this.stickers = const [],
    this.collections = const [],
    this.prints = const [],
    this.blobbers = const [],
    this.steps = const [],
  });

  final List<LibraryItem> stickers;
  final List<LibraryItem> collections;
  final List<LibraryItem> prints;
  final List<BlobberModel> blobbers;

  /// What the agent did, in its own words.
  final List<String> steps;

  bool get isEmpty =>
      stickers.isEmpty &&
      collections.isEmpty &&
      prints.isEmpty &&
      blobbers.isEmpty;

  factory SearchResults.fromJson(Map<String, dynamic> json) {
    final stickers = <LibraryItem>[];
    final collections = <LibraryItem>[];
    final prints = <LibraryItem>[];
    final blobbers = <BlobberModel>[];
    for (final hit in ApiParse.maps(json['hits'])) {
      switch (hit['index']) {
        case 'collections':
          collections.add(
            LibraryItem.fromJson({
              ...hit,
              'subjectType': SubjectType.collection.api,
            }),
          );
        case 'prints':
          prints.add(LibraryItem.fromPrintHit(hit));
        case 'blobbers':
          blobbers.add(BlobberModel.fromJson(hit));
        default:
          stickers.add(LibraryItem.fromJson(hit));
      }
    }
    final steps = json['thoughtSteps'];
    return SearchResults(
      stickers: stickers,
      collections: collections,
      prints: prints,
      blobbers: blobbers,
      steps: [
        if (steps is List)
          for (final s in steps) '$s',
      ],
    );
  }

  @override
  List<Object?> get props => [stickers, collections, prints, blobbers, steps];
}
