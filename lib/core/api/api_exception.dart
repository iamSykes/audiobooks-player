enum ApiError {
  /// No usable connection: no network, wrong address, timeout.
  unreachable,

  /// The server's HTTPS certificate is not trusted by this device.
  certificate,
  unauthorized,
  forbidden,
  notFound,
  rateLimited,

  /// Any other error status.
  server,

  /// Something answered, but not the way Audiobookshelf does.
  unexpected,
}

class ApiException implements Exception {
  const ApiException(this.error, [this.detail]);

  final ApiError error;
  final String? detail;

  /// The server understood, but does not accept what was asked.
  bool get isRejected => detail == 'HTTP 400';

  /// Text that can be shown to a person.
  String get message => switch (error) {
    ApiError.unreachable =>
      "Can't reach the server. Check the address and your connection.",
    ApiError.certificate =>
      "This device doesn't trust the server's security certificate.",
    ApiError.unauthorized => 'Your sign-in is no longer valid.',
    ApiError.forbidden => "Your account doesn't have access to this.",
    ApiError.notFound => 'The server no longer has this.',
    ApiError.rateLimited =>
      'The server is rate-limiting requests. Wait a moment and try again.',
    ApiError.server => 'The server had a problem. Try again shortly.',
    ApiError.unexpected => "This doesn't look like an Audiobookshelf server.",
  };

  @override
  String toString() =>
      'ApiException(${error.name}${detail == null ? '' : ': $detail'})';
}
