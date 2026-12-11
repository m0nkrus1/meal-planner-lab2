import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';

import 'fake_secure_store.dart';

ApiClient buildClient(
  Future<http.Response> Function(http.Request) handler, {
  FakeSecureStore? store,
  Duration? timeout,
  String basePath = '',
  void Function()? onUnauthorized,
}) => ApiClient(
  MockClient(handler),
  host: 'api.test',
  basePath: basePath,
  storage: store,
  timeout: timeout ?? ApiClient.defaultTimeout,
  onUnauthorized: onUnauthorized,
);

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Compile-time proof for R6: remove a case and this stops compiling.
String describe(ApiException e) => switch (e) {
  NoConnectionException() => 'offline',
  UnauthorizedException() => 'unauthorized',
  NotFoundException() => 'not found',
  ClientErrorException(:final statusCode) => 'client $statusCode',
  ServerException(:final statusCode) => 'server $statusCode',
  BadResponseException() => 'bad response',
};

void main() {
  group('requests', () {
    test('builds an https Uri from host, basePath, path and query', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({'meals': []});
      }, basePath: '/api/json/v1/1');

      await client.get('/search.php', query: {'s': 'Arrabiata'});

      expect(seen.method, 'GET');
      expect(seen.url.scheme, 'https');
      expect(seen.url.host, 'api.test');
      expect(seen.url.path, '/api/json/v1/1/search.php');
      expect(seen.url.queryParameters, {'s': 'Arrabiata'});
    });

    test('returns the decoded JSON body', () async {
      final client = buildClient((_) async => jsonResponse({'id': '7'}));

      expect(await client.get('/plans/7'), {'id': '7'});
    });

    test('POST sends a JSON body with a JSON Content-Type', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({'id': '1', 'servings': 2}, 201);
      });

      final created = await client.post('/plans', body: {'servings': 2});

      expect(seen.method, 'POST');
      expect(seen.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(seen.body), {'servings': 2});
      expect(created, {'id': '1', 'servings': 2});
    });

    test('PUT uses the PUT method', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({'id': '1'});
      });

      await client.put('/plans/1', body: {'done': true});

      expect(seen.method, 'PUT');
      expect(seen.url.path, '/plans/1');
    });

    test('DELETE accepts 204 with an empty body', () async {
      final client = buildClient((_) async => http.Response('', 204));

      await expectLater(client.delete('/plans/1'), completes);
    });

    test('DELETE accepts 200 with a JSON body (MockAPI.io)', () async {
      final client = buildClient((_) async => jsonResponse({'id': '1'}));

      await expectLater(client.delete('/plans/1'), completes);
    });
  });

  group('Authorization (R9)', () {
    test('adds the Bearer token from the store', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({});
      }, store: FakeSecureStore('abc123'));

      await client.get('/plans');

      expect(seen.headers['Authorization'], 'Bearer abc123');
    });

    test('a client without a store never sends Authorization', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({});
      });

      await client.get('/search.php');

      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('an empty store sends no Authorization header', () async {
      late http.Request seen;
      final client = buildClient((request) async {
        seen = request;
        return jsonResponse({});
      }, store: FakeSecureStore());

      await client.get('/plans');

      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('reads the token on every request, so sign-in takes effect', () async {
      final headers = <String?>[];
      final store = FakeSecureStore();
      final client = buildClient((request) async {
        headers.add(request.headers['Authorization']);
        return jsonResponse({});
      }, store: store);

      await client.get('/plans');
      store.token = 'fresh';
      await client.get('/plans');

      expect(headers, [null, 'Bearer fresh']);
    });
  });

  group('status mapping', () {
    test('401 becomes UnauthorizedException', () async {
      final client = buildClient((_) async => http.Response('', 401));

      await expectLater(
        client.get('/plans'),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('401 calls onUnauthorized, then throws (F3)', () async {
      var calls = 0;
      final client = buildClient(
        (_) async => http.Response('', 401),
        onUnauthorized: () => calls++,
      );

      await expectLater(
        client.get('/plans'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(calls, 1);
    });

    test('other errors do not call onUnauthorized', () async {
      var calls = 0;
      for (final status in [403, 404, 500]) {
        final client = buildClient(
          (_) async => http.Response('', status),
          onUnauthorized: () => calls++,
        );
        await expectLater(client.get('/plans'), throwsA(isA<ApiException>()));
      }
      expect(calls, 0);
    });

    test('404 becomes NotFoundException', () async {
      final client = buildClient((_) async => http.Response('', 404));

      await expectLater(
        client.get('/plans/99'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('other 4xx becomes ClientErrorException with the status', () async {
      final client = buildClient((_) async => http.Response('', 422));

      await expectLater(
        client.post('/plans', body: {'x': 1}),
        throwsA(
          isA<ClientErrorException>().having(
            (e) => e.statusCode,
            'statusCode',
            422,
          ),
        ),
      );
    });

    test('500 becomes ServerException with the status', () async {
      final client = buildClient((_) async => http.Response('', 500));

      await expectLater(
        client.get('/plans'),
        throwsA(
          isA<ServerException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });
  });

  group('connection failures', () {
    test('SocketException becomes NoConnectionException', () async {
      final client = buildClient(
        (_) async => throw const SocketException('no route'),
      );

      await expectLater(
        client.get('/plans'),
        throwsA(isA<NoConnectionException>()),
      );
    });

    test('http.ClientException becomes NoConnectionException', () async {
      final client = buildClient(
        (_) async => throw http.ClientException('connection closed'),
      );

      await expectLater(
        client.get('/plans'),
        throwsA(isA<NoConnectionException>()),
      );
    });

    test('a server that never answers becomes NoConnectionException', () async {
      final never = Completer<http.Response>();
      final client = buildClient(
        (_) => never.future,
        timeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        client.get('/plans'),
        throwsA(isA<NoConnectionException>()),
      );
    });
  });

  group('bad bodies', () {
    test('invalid JSON becomes BadResponseException', () async {
      final client = buildClient((_) async => http.Response('<html>', 200));

      await expectLater(
        client.get('/plans'),
        throwsA(isA<BadResponseException>()),
      );
    });

    test('an unexpected 3xx becomes BadResponseException', () async {
      final client = buildClient((_) async => http.Response('', 304));

      await expectLater(
        client.get('/plans'),
        throwsA(isA<BadResponseException>()),
      );
    });
  });

  group('ApiException', () {
    test('describe() handles every subclass without a default', () {
      expect(describe(const NoConnectionException()), 'offline');
      expect(describe(const UnauthorizedException()), 'unauthorized');
      expect(describe(const NotFoundException()), 'not found');
      expect(describe(const ClientErrorException(422)), 'client 422');
      expect(describe(const ServerException(503)), 'server 503');
      expect(describe(const BadResponseException('x')), 'bad response');
    });
  });
}
