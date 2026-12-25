import 'package:blob_flutter/configs/remote/api/api_call.dart';
import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:blob_flutter/configs/remote/api/api_parse.dart';
import 'package:blob_flutter/data/models/me/capabilities.dart';
import 'package:blob_flutter/data/models/search/search_models.dart';
import 'package:dio/dio.dart';

abstract final class SearchRepo {
  static Future<ApiResult<SearchResults>> search({
    required String q,
    required SearchMode mode,
    required SearchScope scope,
  }) => ApiCall.get(
    '/api/search',
    (body) => SearchResults.fromJson(ApiCall.asMap(body)),
    query: {
      'q': q,
      'mode': mode.name,
      'limit': 48,
      if (scope != SearchScope.all) 'scope': scope.name,
    },
  );

  static Future<ApiResult<List<String>>> suggest(String q) => ApiCall.get(
    '/api/search',
    (body) => [
      for (final s in ApiParse.maps(ApiCall.asMap(body)['suggestions']))
        ?ApiParse.pickString(s, ['title']),
    ],
    query: {'q': q, 'suggest': '1'},
  );

  /// Image search, or a question the server's agent plans into searches.
  static Future<ApiResult<SearchResults>> agent({
    String q = '',
    SearchMedia? media,
  }) => ApiCall.run((dio) async {
    final res = await dio.post<dynamic>(
      '/api/search/agent',
      data: {
        if (q.isNotEmpty) 'q': q,
        if (media != null)
          'media': {'mime': media.mime, 'data': media.base64Data},
      },
      options: Options(
        receiveTimeout: ApiManager.longTimeout,
        sendTimeout: const Duration(minutes: 2),
      ),
    );
    return SearchResults.fromJson(ApiCall.asMap(res.data));
  });
}
