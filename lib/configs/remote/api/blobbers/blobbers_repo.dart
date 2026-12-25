import 'dart:typed_data';

import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/blobbers/blobber_model.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:dio/dio.dart';

abstract final class BlobbersRepo {
  static Future<ApiResult<CursorPage<BlobberModel>>> list({
    String? q,
    String? cursor,
  }) => ApiCall.get(
    '/api/blobbers',
    (body) => ApiParse.cursorPage(body, BlobberModel.fromJson),
    query: {if (q != null && q.isNotEmpty) 'q': q, 'cursor': ?cursor},
  );

  /// Name lookup for pickers. Includes blobbers without public stickers.
  static Future<ApiResult<List<BlobberModel>>> typeahead(String q) =>
      ApiCall.get(
        '/api/blobbers',
        (body) => ApiParse.cursorPage(body, BlobberModel.fromJson).items,
        query: {'q': q, 'typeahead': '1'},
      );

  static Future<ApiResult<BlobberModel>> get(String idOrSlug) async {
    final direct = await _get(idOrSlug);
    // Servers without slug lookup answer 400 for a slug: walk the directory.
    if (direct.error?.statusCode != 400 || ApiParse.isNumericId(idOrSlug)) {
      return direct;
    }
    String? cursor;
    do {
      final page = await list(cursor: cursor);
      if (page.error != null) return (data: null, error: page.error);
      for (final b in page.data!.items) {
        if (b.slug == idOrSlug) return _get(b.id);
      }
      cursor = page.data!.hasMore ? page.data!.nextCursor : null;
    } while (cursor != null);
    return (data: null, error: const ApiError(kind: ApiErrorKind.notFound));
  }

  static Future<ApiResult<BlobberModel>> _get(String key) => ApiCall.get(
    '/api/blobbers/$key',
    (body) => BlobberModel.fromJson(ApiCall.asMap(body)),
  );

  /// What a blobber shows on their page: stickers, collections or sheets.
  static Future<ApiResult<CursorPage<LibraryItem>>> library(
    String id,
    SubjectType type, {
    String? cursor,
  }) => ApiCall.get(
    '/api/blobbers/$id/${switch (type) {
      SubjectType.sticker => 'stickers',
      SubjectType.collection => 'collections',
      SubjectType.sheet || SubjectType.pack => 'sheets',
    }}',
    (body) => ApiParse.cursorPage(
      body,
      (json) => LibraryItem.fromJson({...json, 'subjectType': type.api}),
    ),
    query: {'cursor': ?cursor},
  );

  static Future<ApiResult<MyBlobber>> me() => ApiCall.get(
    '/api/blobbers/me',
    (body) => MyBlobber.fromJson(ApiCall.asMap(body)),
  );

  static Future<ApiResult<void>> submitProfile(BlobberProfile profile) =>
      ApiCall.run((dio) async {
        await dio.patch<dynamic>('/api/blobbers/me', data: profile.toJson());
      });

  /// [kind] is `banner` or `avatar`. Returns the object id for the profile.
  static Future<ApiResult<String>> uploadMedia(
    String kind,
    Uint8List bytes,
    String mime,
  ) => ApiCall.run((dio) async {
    final res = await dio.post<dynamic>(
      '/api/blobbers/media',
      data: FormData.fromMap({
        'kind': kind,
        'mode': 'staging',
        'file': MultipartFile.fromBytes(
          bytes,
          filename: kind,
          contentType: DioMediaType.parse(mime),
        ),
      }),
      options: Options(sendTimeout: const Duration(minutes: 2)),
    );
    return '${ApiCall.asMap(res.data)['objectId']}';
  });

  static Future<ApiResult<void>> requestAssociation({
    required String blobberId,
    required String message,
  }) => ApiCall.run((dio) async {
    await dio.post<dynamic>(
      '/api/blobber-association-requests',
      data: {'targetBlobberId': blobberId, 'message': message},
    );
  });
}
