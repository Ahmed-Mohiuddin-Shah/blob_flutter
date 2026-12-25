import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/collections/collection_model.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/prints/print_models.dart';
import 'package:dio/dio.dart';

abstract final class CollectionsRepo {
  static Future<ApiResult<CursorPage<CollectionModel>>> list({
    String? q,
    String? cursor,
  }) => ApiCall.get(
    '/api/collections',
    (body) => ApiParse.cursorPage(body, CollectionModel.fromJson),
    query: {if (q != null && q.isNotEmpty) 'q': q, 'cursor': ?cursor},
  );

  /// The user's collections, plus the ids of those that already hold [id].
  static Future<
    ApiResult<({List<CollectionModel> collections, Set<String> holding})>
  >
  mine({SubjectType? containsType, String? containsId}) =>
      ApiCall.run((dio) async {
        final all = <CollectionModel>[];
        final holding = <String>{};
        String? cursor;
        do {
          final res = await dio.get<dynamic>(
            '/api/collections',
            queryParameters: {
              'mine': '1',
              'containsType': ?containsType?.api,
              'containsId': ?containsId,
              'cursor': ?cursor,
            },
          );
          final page = ApiParse.cursorPage(res.data, CollectionModel.fromJson);
          all.addAll(page.items);
          final ids = ApiCall.asMap(res.data)['memberCollectionIds'];
          if (ids is List) holding.addAll(ids.map((e) => '$e'));
          cursor = page.hasMore ? page.nextCursor : null;
        } while (cursor != null);
        return (collections: all, holding: holding);
      });

  static Future<ApiResult<CollectionModel>> get(String slug) => ApiCall.get(
    '/api/collections/$slug',
    (body) => CollectionModel.fromJson(ApiCall.asMap(body)),
  );

  static Future<ApiResult<CollectionModel>> create({
    required String name,
    String description = '',
    List<String> tags = const [],
    String? stickerId,
  }) => ApiCall.run((dio) async {
    final res = await dio.post<dynamic>(
      '/api/collections',
      data: {
        'name': name,
        'description': description,
        'tags': tags.join(','),
        'stickerId': ?stickerId,
      },
    );
    return CollectionModel.fromJson(ApiCall.asMap(res.data));
  });

  static Future<ApiResult<void>> update(
    String slug, {
    required String name,
    required String description,
    required List<String> tags,
  }) => ApiCall.run((dio) async {
    await dio.patch<dynamic>(
      '/api/collections/$slug',
      data: {'name': name, 'description': description, 'tags': tags.join(',')},
    );
  });

  static Future<ApiResult<void>> addItem(
    String slug,
    SubjectType type,
    String id,
  ) => ApiCall.run((dio) async {
    await dio.post<dynamic>(
      '/api/collections/$slug/stickers',
      data: {'subjectType': type.api, 'subjectId': id},
    );
  });

  static Future<ApiResult<void>> removeItem(
    String slug,
    SubjectType type,
    String id,
  ) => ApiCall.run((dio) async {
    await dio.delete<dynamic>(
      '/api/collections/$slug/stickers/$id',
      queryParameters: {'subjectType': type.api},
    );
  });

  /// Needs at least two sheets in the collection.
  static Future<ApiResult<PrintModel>> makePack(String slug) =>
      ApiCall.run((dio) async {
        final res = await dio.post<dynamic>(
          '/api/collections/$slug/pack',
          options: Options(receiveTimeout: ApiManager.longTimeout),
        );
        return PrintModel.fromJson(PrintKind.pack, ApiCall.asMap(res.data));
      });
}
