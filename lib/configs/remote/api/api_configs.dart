import 'package:blob_flutter/configs/app/global/env_configs.dart';
import 'package:blob_flutter/configs/remote/api/token_refresher.dart';
import 'package:blob_flutter/configs/utils/secure_storage.dart';
import 'package:dio/dio.dart';

/// One client for guests and members: the token is attached whenever there is
/// one, so members see their own private and pending items.
class ApiManager {
  ApiManager._() {
    dio.interceptors.add(
      InterceptorsWrapper(onRequest: _authorize, onError: _retryUnauthorized),
    );
  }

  static final ApiManager instance = ApiManager._();

  /// Encodes run inside the request on some routes (sheets, packs).
  static const longTimeout = Duration(minutes: 3);

  final Dio dio = Dio(
    BaseOptions(
      baseUrl: EnvConfigs.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ),
  );

  Future<void> _authorize(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    await TokenRefresher.refreshIfExpiring();
    final token = await secureStorage.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<void> _retryUnauthorized(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final hadToken = request.headers.containsKey('Authorization');
    if (error.response?.statusCode != 401 ||
        !hadToken ||
        request.extra['retried'] == true ||
        !await TokenRefresher.refresh()) {
      return handler.next(error);
    }
    request.extra['retried'] = true;
    final body = request.data;
    // A sent form can't be sent again; clone it.
    if (body is FormData) request.data = body.clone();
    try {
      handler.resolve(await dio.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
