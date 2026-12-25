import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:dio/dio.dart';

abstract final class PrintsRepo {
  /// Sheets and packs are encoded before the server answers.
  static final _encode = Options(receiveTimeout: ApiManager.longTimeout);

  static Future<ApiResult<CursorPage<PrintModel>>> list(
    PrintKind kind, {
    String? q,
    String? cursor,
    bool mine = false,
  }) => ApiCall.get(
    '/api/${kind.path}',
    (body) =>
        ApiParse.cursorPage(body, (json) => PrintModel.fromJson(kind, json)),
    query: {
      if (q != null && q.isNotEmpty) 'q': q,
      'cursor': ?cursor,
      if (mine) 'mine': '1',
    },
  );

  static Future<ApiResult<PrintModel>> get(
    PrintKind kind,
    String idOrSlug,
  ) async {
    final direct = await _get(kind, idOrSlug);
    // Servers without slug lookup answer 400 for a slug: find the id by name.
    if (direct.error?.statusCode != 400 || ApiParse.isNumericId(idOrSlug)) {
      return direct;
    }
    final words = idOrSlug.replaceAll('-', ' ');
    for (final mine in [false, true]) {
      final found = await list(kind, q: words, mine: mine);
      for (final p in found.data?.items ?? const <PrintModel>[]) {
        if (p.slug == idOrSlug) return _get(kind, p.id);
      }
    }
    return (data: null, error: const ApiError(kind: ApiErrorKind.notFound));
  }

  static Future<ApiResult<PrintModel>> _get(PrintKind kind, String key) =>
      ApiCall.get(
        '/api/${kind.path}/$key',
        (body) => PrintModel.fromJson(kind, ApiCall.asMap(body)),
      );

  static Future<ApiResult<PrintModel>> createSheet({
    required String name,
    required String description,
    required Map<String, dynamic> document,
    required List<String> stickerIds,
    required bool acknowledgeNonPublic,
  }) => _create(PrintKind.sheet, {
    'name': name,
    'description': description,
    'document': document,
    'stickerIds': stickerIds,
    'acknowledgeNonPublic': acknowledgeNonPublic,
  });

  static Future<ApiResult<PrintModel>> createPack({
    required String name,
    required String description,
    required List<String> sheetIds,
  }) => _create(PrintKind.pack, {
    'name': name,
    'description': description,
    'sheetIds': sheetIds,
  });

  static Future<ApiResult<PrintModel>> _create(
    PrintKind kind,
    Map<String, dynamic> data,
  ) => ApiCall.run((dio) async {
    final res = await dio.post<dynamic>(
      '/api/${kind.path}',
      data: data,
      options: _encode,
    );
    return PrintModel.fromJson(kind, ApiCall.asMap(res.data));
  });

  static Future<ApiResult<void>> retry(PrintKind kind, String id) =>
      ApiCall.run((dio) async {
        await dio.post<dynamic>('/api/${kind.path}/$id', options: _encode);
      });
}
