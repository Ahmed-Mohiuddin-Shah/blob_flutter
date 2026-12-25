import 'package:blob_flutter/configs/remote/api/api_configs.dart';
import 'package:blob_flutter/configs/remote/api/api_error.dart';
import 'package:blob_flutter/configs/utils/app_logger.dart';
import 'package:dio/dio.dart';

typedef ApiResult<T> = ({T? data, ApiError? error});

/// Shared request helpers, so every repo fails the same way.
abstract final class ApiCall {
  static Dio get _dio => ApiManager.instance.dio;

  static Future<ApiResult<T>> run<T>(Future<T> Function(Dio dio) call) async {
    try {
      return (data: await call(_dio), error: null);
    } on DioException catch (e) {
      return (data: null, error: ApiError.fromDio(e));
    } catch (e, st) {
      appLog.severe('Unexpected API failure: $e', e, st);
      return (data: null, error: const ApiError());
    }
  }

  static Future<ApiResult<T>> get<T>(
    String path,
    T Function(dynamic body) parse, {
    Map<String, dynamic>? query,
  }) => run((dio) async {
    final res = await dio.get<dynamic>(path, queryParameters: query);
    return parse(res.data);
  });

  static Map<String, dynamic> asMap(dynamic body) =>
      Map<String, dynamic>.from(body as Map);
}
