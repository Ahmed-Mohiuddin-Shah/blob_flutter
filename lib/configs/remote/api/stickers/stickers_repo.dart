import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/categories/category_model.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/stickers/sticker_details_form.dart';
import 'package:blob_flutter/data/models/stickers/sticker_model.dart';

abstract final class StickersRepo {
  static Future<ApiResult<CursorPage<StickerModel>>> list({
    String? q,
    String? category,
    String? cursor,
    bool mine = false,
    String? status,
  }) => ApiCall.get(
    '/api/stickers',
    (body) => ApiParse.cursorPage(body, StickerModel.fromJson),
    query: {
      if (q != null && q.isNotEmpty) 'q': q,
      'category': ?category,
      'cursor': ?cursor,
      if (mine) 'mine': '1',
      'status': ?status,
    },
  );

  static Future<ApiResult<StickerModel>> get(String idOrSlug) async {
    final direct = await _get(idOrSlug);
    // Servers without slug lookup answer 500 for a slug: find the id by search.
    if (direct.error?.statusCode != 500 || ApiParse.isNumericId(idOrSlug)) {
      return direct;
    }
    final found = await list(q: idOrSlug.replaceAll('-', ' '));
    if (found.error != null) return (data: null, error: found.error);
    for (final s in found.data!.items) {
      if (s.slug == idOrSlug) return _get(s.id);
    }
    return (data: null, error: const ApiError(kind: ApiErrorKind.notFound));
  }

  static Future<ApiResult<StickerModel>> _get(String key) => ApiCall.get(
    '/api/stickers/$key',
    (body) => StickerModel.fromJson(ApiCall.asMap(body)),
  );

  static Future<ApiResult<List<CategoryModel>>> categories() => ApiCall.get(
    '/api/categories',
    (body) => ApiParse.cursorPage(body, CategoryModel.fromJson).items,
  );

  static Future<ApiResult<List<String>>> tags(String q) => ApiCall.get(
    '/api/tags',
    (body) => ApiParse.cursorPage(body, (m) => '${m['name']}').items,
    query: {'q': q},
  );

  /// An approved sticker goes back to review after this.
  static Future<ApiResult<void>> update(String id, StickerDetailsForm form) =>
      ApiCall.run((dio) async {
        await dio.patch<dynamic>('/api/stickers/$id', data: form.toFields());
      });

  static Future<ApiResult<void>> claim(
    String id, {
    required String reason,
    required String contactName,
    required String contactEmail,
    String? blobberId,
    String? blobberName,
    String? sourceUrl,
    String? message,
  }) => ApiCall.run((dio) async {
    await dio.post<dynamic>(
      '/api/stickers/$id/attribution-claims',
      data: {
        'reason': reason,
        'contactName': contactName,
        'contactEmail': contactEmail,
        'proposedBlobberId': ?blobberId,
        if (blobberId == null) 'proposedBlobberDisplayName': ?blobberName,
        'proposedSourceUrl': ?sourceUrl,
        'message': ?message,
      },
    );
  });

  /// The bytes of a picture or clip.
  static Future<ApiResult<Uint8List>> file(String url) =>
      ApiCall.run((dio) async {
        final res = await dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        return Uint8List.fromList(res.data!);
      });
}
