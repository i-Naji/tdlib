part of 'engine.dart';

/// TDLib answered a typed request with an error.
final class TdException implements Exception {
  /// Creates the exception for [error] returned by [request].
  const TdException(this.error, this.request);

  /// The TDLib error.
  final TdError error;

  /// The request that failed.
  final TdFunction request;

  /// TDLib error code (e.g. 400, 401, 429).
  int get code => error.code;

  /// TDLib error message (e.g. `PHONE_NUMBER_INVALID`).
  String get message => error.message;

  @override
  String toString() =>
      'TdException(${request.getConstructor()}): ${error.code} ${error.message}';
}

/// TDLib answered with an object of a type the request doesn't return.
final class TdUnexpectedResponseException implements Exception {
  /// Creates the exception.
  const TdUnexpectedResponseException(this.response, this.request);

  /// What TDLib returned; null when the reply couldn't be decoded.
  final TdObject? response;

  /// The request.
  final TdFunction request;

  @override
  String toString() =>
      'TdUnexpectedResponseException(${request.getConstructor()}): '
      'got ${response?.getConstructor()}';
}

/// The client was closed before the request completed.
final class TdClientClosedException implements Exception {
  /// Creates the exception for client [clientId] (0 means all of [Tdlib]).
  const TdClientClosedException(this.clientId);

  /// The closed client.
  final int clientId;

  @override
  String toString() => 'TdClientClosedException(client $clientId)';
}

/// The transport stopped receiving, and every pending request failed with
/// this. Call [Tdlib.resume] (e.g. when the app returns to the foreground)
/// to start receiving again.
final class TdTransportException implements Exception {
  /// Creates the exception.
  const TdTransportException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'TdTransportException: $message';
}

/// The TDLib library in use isn't the version this package's API was
/// generated for.
final class TdVersionMismatchException implements Exception {
  /// Creates the exception.
  const TdVersionMismatchException({
    required this.nativeVersion,
    required this.nativeCommit,
  });

  /// TDLib version reported by the library.
  final String nativeVersion;

  /// TDLib commit reported by the library.
  final String nativeCommit;

  @override
  String toString() =>
      'TdVersionMismatchException: TDLib $nativeVersion ($nativeCommit) is '
      'loaded, but this API was generated for $tdlibVersion '
      '($tdlibSchemaCommit). Use the builds from hook/tdjson_sources.json, or '
      'start with checkVersion: false if you know the schemas match.';
}
