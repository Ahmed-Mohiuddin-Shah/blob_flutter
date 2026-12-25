import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:dio/dio.dart';

typedef Reply = ({int status, Object body});
typedef Handler = Reply Function(RequestOptions request);

/// Stands in for the server. Unknown paths answer 404.
class FakeApi implements HttpClientAdapter {
  final Map<String, Handler> routes = {};
  final List<RequestOptions> requests = [];

  static FakeApi install() {
    final api = FakeApi();
    ApiManager.instance.dio.httpClientAdapter = api;
    return api;
  }

  static dynamic fixture(String name) =>
      jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

  void on(String route, Object body, {int status = 200}) =>
      routes[route] = (_) => (status: status, body: body);

  RequestOptions last(String route) =>
      requests.lastWhere((r) => '${r.method} ${r.path}' == route);

  Iterable<RequestOptions> all(String route) =>
      requests.where((r) => '${r.method} ${r.path}' == route);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final handler = routes['${options.method} ${options.path}'];
    final reply = handler?.call(options) ?? (status: 404, body: {'error': ''});
    if (reply.status == 0) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (reply.body case final Uint8List bytes) {
      return ResponseBody.fromBytes(bytes, reply.status);
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, String> fieldsOf(RequestOptions r) =>
    Map.fromEntries((r.data as FormData).fields);

Set<String> filesOf(RequestOptions r) => {
  for (final f in (r.data as FormData).files) f.key,
};
