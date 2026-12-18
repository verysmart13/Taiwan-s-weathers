import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taiwan_meteo/api/api.dart';

import 'fixture_loader.dart';

const _key = 'FAKE-KEY-123';

Future<CwaApiException> _failure(
  http.Client client, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final api = CwaApiClient(httpClient: client, timeout: timeout);
  try {
    await api.fetchRecords('F-C0032-001', authorization: _key);
  } on CwaApiException catch (error) {
    return error;
  }
  fail('expected CwaApiException');
}

http.Response _utf8(String body, int status, {String type = 'json'}) =>
    http.Response.bytes(
      utf8.encode(body),
      status,
      headers: {'content-type': 'application/$type; charset=utf-8'},
    );

void _expectNoSecrets(CwaApiException error) {
  for (final text in [error.toString(), error.message]) {
    expect(text, isNot(contains(_key)));
    expect(text, isNot(contains('opendata.cwa.gov.tw')));
    expect(text, isNot(contains('Authorization=')));
  }
}

void main() {
  group('UT-04 CWA HTTP errors', () {
    test(
      '401 plain-text body (official auth_error.txt) is authRejected',
      () async {
        final body = fixtureText('auth_error.txt');
        final error = await _failure(
          MockClient(
            (_) async => http.Response(
              body,
              401,
              headers: {'content-type': 'application/octet-stream'},
            ),
          ),
        );
        expect(error.kind, CwaErrorKind.authRejected);
        expect(error.message, '授權碼無效或無權存取，請檢查設定');
        _expectNoSecrets(error);
      },
    );

    test('403 is authRejected even with a JSON body', () async {
      final error = await _failure(
        MockClient((_) async => _utf8('{"success":"true","records":{}}', 403)),
      );
      expect(error.kind, CwaErrorKind.authRejected);
    });

    test('429 is rateLimited and 500/503 are server errors', () async {
      expect(
        (await _failure(MockClient((_) async => _utf8('slow down', 429)))).kind,
        CwaErrorKind.rateLimited,
      );
      for (final status in [500, 503]) {
        final error = await _failure(
          MockClient((_) async => _utf8('oops', status)),
        );
        expect(error.kind, CwaErrorKind.server);
        _expectNoSecrets(error);
      }
    });

    test(
      'invalid JSON, success=false, missing records, wrong id are invalidData',
      () async {
        final bodies = <String>[
          '{not json',
          '{"success":false,"records":{}}',
          '{"success":"false","records":{}}',
          '{"success":"true"}',
          '{"success":"true","records":[]}',
          '{"success":"true","result":{"resource_id":"O-A0003-001"},"records":{}}',
          '[]',
        ];
        for (final body in bodies) {
          final error = await _failure(
            MockClient((_) async => _utf8(body, 200)),
          );
          expect(error.kind, CwaErrorKind.invalidData, reason: body);
          _expectNoSecrets(error);
        }
      },
    );

    test('success may be boolean true or string "true"', () async {
      for (final flag in ['true', '"true"']) {
        final api = CwaApiClient(
          httpClient: MockClient(
            (_) async => _utf8('{"success":$flag,"records":{"a":1}}', 200),
          ),
        );
        final records = await api.fetchRecords(
          'F-C0032-001',
          authorization: _key,
        );
        expect(records, {'a': 1});
      }
    });

    test(
      'ClientException and timeout are network errors without the URI',
      () async {
        final clientError = await _failure(
          MockClient(
            (request) async => throw http.ClientException(
              'failed ${request.url}',
              request.url,
            ),
          ),
        );
        expect(clientError.kind, CwaErrorKind.network);
        expect(clientError.message, '無法連線，請檢查網路、授權碼或瀏覽器跨來源限制');
        _expectNoSecrets(clientError);

        final never = Completer<http.Response>();
        final timeout = await _failure(
          MockClient((_) => never.future),
          timeout: const Duration(milliseconds: 20),
        );
        expect(timeout.kind, CwaErrorKind.network);
        _expectNoSecrets(timeout);
      },
    );
  });
}
