import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/common/cursor_page.dart';
import 'package:blob_flutter/data/models/common/subject_type.dart';
import 'package:blob_flutter/data/models/library/library_item.dart';
import 'package:dio/dio.dart';

abstract final class FavouritesRepo {
  static Future<ApiResult<CursorPage<LibraryItem>>> list({
    String? q,
    String? cursor,
  }) => ApiCall.get(
    '/api/favourites',
    (body) => ApiParse.cursorPage(body, LibraryItem.fromJson),
    query: {if (q != null && q.isNotEmpty) 'q': q, 'cursor': ?cursor},
  );

  /// Returns the new like count when the server sends one.
  static Future<ApiResult<({int? likes})>> set(
    SubjectType type,
    String id, {
    required bool favourited,
  }) => ApiCall.run((dio) async {
    final res = await dio.request<dynamic>(
      '/api/favourites',
      data: {'subjectType': type.api, 'subjectId': id},
      options: Options(method: favourited ? 'PUT' : 'DELETE'),
    );
    return (likes: ApiParse.asInt(ApiCall.asMap(res.data)['likesCount']));
  });
}
