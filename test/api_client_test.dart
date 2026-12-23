import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lmd_partner/core/api_client.dart';
import 'package:lmd_partner/core/api_config.dart';

class _MemoryTokenStorage implements SessionTokenStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> delete() async {
    value = null;
  }
}

class _RecordingClient extends http.BaseClient {
  _RecordingClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      handler;
  http.BaseRequest? lastRequest;
  bool isClosed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    lastRequest = request;
    return handler(request);
  }

  @override
  void close() {
    isClosed = true;
  }
}

http.StreamedResponse _response(int statusCode, String body) {
  return http.StreamedResponse(
    Stream<List<int>>.value(utf8.encode(body)),
    statusCode,
  );
}

void main() {
  const baseUrl = 'https://partner-api.example.test/staging';

  test('GET restores and sends the secure bearer token', () async {
    final storage = _MemoryTokenStorage()..value = 'stored-token';
    final client =
        _RecordingClient((_) async => _response(200, '{"status":"draft"}'));
    final api = ApiClient(
      client: client,
      tokenStorage: storage,
      baseUrl: baseUrl,
    );

    await api.restoreSession();
    final response = await api.get('session');

    expect(api.token, 'stored-token');
    expect(response['status'], 'draft');
    expect(
      client.lastRequest!.url,
      Uri.parse(
        '$baseUrl/lmd/api/v1/partner-onboarding/session',
      ),
    );
    expect(client.lastRequest!.headers['Authorization'], 'Bearer stored-token');

    await api.clearSession();
    expect(api.token, isEmpty);
    expect(storage.value, isNull);
    api.close();
    expect(client.isClosed, isTrue);
  });

  test('POST serializes JSON and preserves the exact server status', () async {
    final client = _RecordingClient((_) async => _response(422, ''));
    final api = ApiClient(
      client: client,
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: baseUrl,
    );

    await expectLater(
      api.post('password-login', {'email': 'partner@example.test'}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          422,
        ),
      ),
    );
    final request = client.lastRequest! as http.Request;
    expect(jsonDecode(request.body), {'email': 'partner@example.test'});

    api.close();
  });

  test('expired session is surfaced as 401', () async {
    final client = _RecordingClient((_) async => _response(401, ''));
    final api = ApiClient(
      client: client,
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: baseUrl,
    );

    await expectLater(
      api.get('session'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
    api.close();
  });

  test('multipart uploads use the injected client and bearer token', () async {
    final client =
        _RecordingClient((_) async => _response(201, '{"status":"pending"}'));
    final api = ApiClient(
      client: client,
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: baseUrl,
    );
    await api.setToken('upload-token');

    final response = await api.multipart(
      'submit',
      {'propertyType': 'Hotel'},
      {
        'images': [
          http.MultipartFile.fromBytes(
            'images',
            [1, 2, 3],
            filename: 'property.jpg',
          ),
        ],
      },
    );

    expect(client.lastRequest, isA<http.MultipartRequest>());
    expect(client.lastRequest!.headers['Authorization'], 'Bearer upload-token');
    final request = client.lastRequest! as http.MultipartRequest;
    expect(request.fields['propertyType'], 'Hotel');
    expect(request.files.single.filename, 'property.jpg');
    expect(await response.stream.bytesToString(), '{"status":"pending"}');
    api.close();
  });

  test('insecure API base URL fails before a request is sent', () async {
    final client = _RecordingClient((_) async => _response(200, '{}'));
    final api = ApiClient(
      client: client,
      tokenStorage: _MemoryTokenStorage(),
      baseUrl: 'http://partner-api.example.test',
    );

    await expectLater(
        api.get('session'), throwsA(isA<ApiConfigurationException>()));
    expect(client.lastRequest, isNull);
    api.close();
  });

  test('endpoint path cannot replace the configured API host', () {
    final endpoint = ApiConfig.endpoint(
      'session',
      configuredBaseUrl: 'https://partner-api.example.test//attacker',
    );

    expect(endpoint.host, 'partner-api.example.test');
    expect(
      endpoint.path,
      '/attacker/lmd/api/v1/partner-onboarding/session',
    );
  });

  test('API base with v1 path does not duplicate the API prefix', () {
    final endpoint = ApiConfig.endpoint(
      'session',
      configuredBaseUrl: 'https://api.example.test/lmd/api/v1',
    );

    expect(
      endpoint,
      Uri.parse(
        'https://api.example.test/lmd/api/v1/partner-onboarding/session',
      ),
    );
  });
}
