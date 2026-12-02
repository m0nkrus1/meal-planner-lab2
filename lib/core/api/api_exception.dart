/// Every failure the data layer can report. Screens `switch` on this type
/// exhaustively (R6): no `default`, no `catch (e) {}`.
///
/// This is the one file in lib/ with several classes: a sealed class and its
/// subclasses must live in the same library, so this is the justified
/// exception to "one class per file" (R34).
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Socket error, timeout or a dropped connection.
final class NoConnectionException extends ApiException {
  const NoConnectionException([super.message = 'No connection to the server']);
}

/// 401: no token, or the token is no longer valid.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException([super.message = 'Please sign in again']);
}

/// 404: the resource does not exist.
final class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Not found']);
}

/// Any other 4xx (400, 422, ...). The status is kept for the UI and tests.
final class ClientErrorException extends ApiException {
  const ClientErrorException(
    this.statusCode, [
    super.message = 'The server rejected the request',
  ]);

  final int statusCode;
}

/// 5xx: the server failed.
final class ServerException extends ApiException {
  const ServerException(
    this.statusCode, [
    super.message = 'The server had a problem',
  ]);

  final int statusCode;
}

/// A reply we cannot use: invalid JSON, an unexpected status, a field of the
/// wrong type (R15: repositories put the resource and field in the message).
final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
