import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:developer' show log;
import 'dart:io' show SocketException;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/secure_store.dart';

/// The only place that talks HTTP (R5, R10). Repositories call get / post /
/// put / delete and receive decoded JSON or an [ApiException].
class ApiClient {
  /// [storage] is nullable on purpose (R9). The collection client gets the
  /// real store, so every request carries its Bearer token. The catalogue
  /// client (TheMealDB, a third-party host) gets none, so it can never send
  /// our token to someone else's server.
  ApiClient(
    this._client, {
    required this.host,
    this.basePath = '',
    SecureStore? storage,
    this.onUnauthorized,
    this.timeout = defaultTimeout,
  })
    // Public param name 'storage', private field '_storage'; the lint's
    // suggested fix would leak the private name into the public API.
    // ignore: prefer_initializing_formals
    : _storage = storage;

  /// Production wiring with a real http.Client. It lives here so that only
  /// core/api names the http package (R10); buildDependencies uses it as the
  /// default factory and tests replace it with a MockClient.
  static ApiClient live({
    required String host,
    String basePath = '',
    SecureStore? storage,
    void Function()? onUnauthorized,
  }) => ApiClient(
    http.Client(),
    host: host,
    basePath: basePath,
    storage: storage,
    onUnauthorized: onUnauthorized,
  );

  /// The one place to change the timeout (defence task 3).
  static const defaultTimeout = Duration(seconds: 10);

  final http.Client _client;
  final String host;

  /// Path prefix shared by all calls, e.g. '/api/json/v1/1' for TheMealDB.
  final String basePath;
  final Duration timeout;
  final SecureStore? _storage;

  /// F3: called on every 401, before [UnauthorizedException] is thrown. The
  /// composition root passes AuthNotifier.signOut, so an expired token sends
  /// the user back to the login screen. The catalogue client gets none.
  final void Function()? onUnauthorized;

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> post(String path, {required Object body}) =>
      _send('POST', path, body: body);

  Future<Object?> put(String path, {required Object body}) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) async {
    await _send('DELETE', path);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final uri = Uri.https(host, '$basePath$path', query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    // R9: the only place a token is read. Repositories and screens never
    // see it, and it is never logged.
    final token = await _storage?.readToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final watch = Stopwatch()..start();
    final http.Response response;
    try {
      response = await _roundTrip(request).timeout(timeout);
    } on SocketException {
      throw _offline(method, uri, watch);
    } on TimeoutException {
      throw _offline(method, uri, watch);
    } on http.ClientException {
      throw _offline(method, uri, watch);
    }

    _log(method, uri.path, '${response.statusCode}', watch);
    _check(response);
    return _decode(response);
  }

  Future<http.Response> _roundTrip(http.Request request) async {
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  NoConnectionException _offline(String method, Uri uri, Stopwatch watch) {
    _log(method, uri.path, 'no connection', watch);
    return const NoConnectionException();
  }

  void _check(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;
    if (code == 401) {
      onUnauthorized?.call();
      throw const UnauthorizedException();
    }
    if (code == 404) throw const NotFoundException();
    if (code >= 500) throw ServerException(code);
    if (code >= 400) throw ClientErrorException(code);
    throw BadResponseException('Unexpected status $code from $host');
  }

  Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null; // 204 No Content
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (e) {
      throw BadResponseException('Invalid JSON from $host: ${e.message}');
    }
  }

  /// R11: method, path, status and time in debug only. Never headers.
  void _log(String method, String path, String status, Stopwatch watch) {
    if (!kDebugMode) return;
    log(
      '$method $path -> $status (${watch.elapsedMilliseconds} ms)',
      name: 'api',
    );
  }
}
