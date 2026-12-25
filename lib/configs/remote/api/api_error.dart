import 'package:blob_flutter/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

enum ApiErrorKind {
  offline,
  timeout,
  signIn,
  forbidden,
  notFound,
  server,
  other,
}

class ApiError extends Equatable {
  const ApiError({
    this.kind = ApiErrorKind.other,
    this.message,
    this.statusCode,
    this.data = const {},
  });

  factory ApiError.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    final data = body is Map
        ? Map<String, dynamic>.from(body)
        : const <String, dynamic>{};
    final error = data['error'];
    return ApiError(
      kind: _kind(e.type, status),
      // 5xx bodies hold internals, not something to show people.
      message: error is String && error.isNotEmpty && (status ?? 0) < 500
          ? error
          : null,
      statusCode: status,
      data: data,
    );
  }

  final ApiErrorKind kind;

  /// Written by the server for the user. Prefer [text] in UI.
  final String? message;
  final int? statusCode;

  /// Rest of the error body, e.g. `code` or the `slug` of a duplicate pack.
  final Map<String, dynamic> data;

  String? get code => data['code'] as String?;

  static ApiErrorKind _kind(DioExceptionType type, int? status) =>
      switch (type) {
        DioExceptionType.connectionError => ApiErrorKind.offline,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => ApiErrorKind.timeout,
        _ => switch (status) {
          401 => ApiErrorKind.signIn,
          403 => ApiErrorKind.forbidden,
          404 => ApiErrorKind.notFound,
          final s? when s >= 500 => ApiErrorKind.server,
          _ => ApiErrorKind.other,
        },
      };

  String text(AppLocalizations l10n) =>
      message ??
      switch (kind) {
        ApiErrorKind.offline => l10n.errorOffline,
        ApiErrorKind.timeout => l10n.errorTimeout,
        ApiErrorKind.signIn => l10n.errorSignIn,
        ApiErrorKind.forbidden => l10n.errorForbidden,
        ApiErrorKind.notFound => l10n.errorNotFound,
        ApiErrorKind.server => l10n.errorServer,
        ApiErrorKind.other => l10n.errorGeneric,
      };

  @override
  List<Object?> get props => [kind, message, statusCode, data];

  @override
  String toString() => 'ApiError($kind, $statusCode): $message';
}
