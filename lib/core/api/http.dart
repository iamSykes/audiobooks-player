import 'dart:io';

import 'package:dio/dio.dart';

import 'api_exception.dart';

Dio createDio({Duration connectTimeout = const Duration(seconds: 10)}) =>
    Dio(
        BaseOptions(
          connectTimeout: connectTimeout,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
        ),
      )
      // Large library pages are decoded off the UI thread.
      ..transformer = BackgroundTransformer();

/// Appends an API path to the server address, keeping any sub-path in it.
Uri resolve(Uri base, String path, [Map<String, String>? query]) =>
    base.replace(path: '${base.path}$path', queryParameters: query);

/// Turns Dio errors into [ApiException]. Never includes the URL or headers,
/// so tokens cannot end up in an error message.
ApiException toApiException(DioException e) {
  final status = e.response?.statusCode;
  if (status != null) {
    return ApiException(switch (status) {
      401 => ApiError.unauthorized,
      403 => ApiError.forbidden,
      404 => ApiError.notFound,
      429 => ApiError.rateLimited,
      _ => ApiError.server,
    }, 'HTTP $status');
  }
  if (e.type == DioExceptionType.badCertificate ||
      '${e.error}'.contains('CERTIFICATE_VERIFY_FAILED')) {
    return const ApiException(ApiError.certificate);
  }
  if (e.error is FormatException) {
    return const ApiException(ApiError.unexpected, 'not JSON');
  }
  return ApiException(
    ApiError.unreachable,
    e.error is SocketException ? 'socket' : e.type.name,
  );
}
