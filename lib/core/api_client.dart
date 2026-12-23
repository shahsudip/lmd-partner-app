import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract interface class SessionTokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

class SecureSessionTokenStorage implements SessionTokenStorage {
  SecureSessionTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
                resetOnError: true,
              ),
            );

  static const _tokenKey = 'lmd_partner_access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _tokenKey);

  @override
  Future<void> write(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> delete() => _storage.delete(key: _tokenKey);
}

class ApiClient {
  ApiClient({
    http.Client? client,
    SessionTokenStorage? tokenStorage,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _tokenStorage = tokenStorage ?? SecureSessionTokenStorage(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final SessionTokenStorage _tokenStorage;
  final String _baseUrl;
  String _token = '';

  Future<void> restoreSession() async {
    _token = await _tokenStorage.read() ?? '';
  }

  Future<void> setToken(String token) async {
    _token = token;
    await _tokenStorage.write(token);
  }

  Future<void> clearSession() async {
    _token = '';
    await _tokenStorage.delete();
  }

  String get token => _token;

  void close() {
    _client.close();
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> get(String path) async {
    _ensureConfigured();
    try {
      final response = await _client
          .get(_endpoint(path), headers: _headers)
          .timeout(const Duration(seconds: 30));
      return _decode(response);
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach the server. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Unable to reach the server. Check your connection and try again.',
      );
    }
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    bool formEncoded = false,
  }) async {
    _ensureConfigured();
    try {
      final response = await _client
          .post(
            _endpoint(path),
            headers: formEncoded
                ? {
                    ..._headers,
                    'Content-Type': 'application/x-www-form-urlencoded'
                  }
                : _headers,
            body: formEncoded
                ? body.map((key, value) => MapEntry(key, value.toString()))
                : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      return _decode(response);
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach the server. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Unable to reach the server. Check your connection and try again.',
      );
    }
  }

  Future<http.StreamedResponse> multipart(
    String path,
    Map<String, String> fields,
    Map<String, List<http.MultipartFile>> files,
  ) async {
    _ensureConfigured();
    final request = http.MultipartRequest('POST', _endpoint(path));
    request.headers['Accept'] = 'application/json';
    if (_token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.fields.addAll(fields);
    for (final entry in files.entries) {
      for (final file in entry.value) {
        request.files.add(file);
      }
    }
    try {
      return await _client.send(request).timeout(const Duration(seconds: 60));
    } on http.ClientException {
      throw const ApiException(
        'Upload interrupted. Check your connection and try again.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Upload interrupted. Check your connection and try again.',
      );
    }
  }

  void _ensureConfigured() {
    if (!ApiConfig.isSecureUrl(_baseUrl)) {
      throw const ApiConfigurationException(
        'API_BASE is not configured with an HTTPS URL.',
      );
    }
  }

  Uri _endpoint(String path) =>
      ApiConfig.endpoint(path, configuredBaseUrl: _baseUrl);

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode == 401) {
      throw const ApiException(
        'Your session has expired. Sign in again.',
        statusCode: 401,
      );
    }
    if (response.statusCode == 403) {
      throw const ApiException(
        'This account is not authorized for that action.',
        statusCode: 403,
      );
    }
    if (response.statusCode == 400 || response.statusCode == 422) {
      throw ApiException(
        'The server rejected the submitted details.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode == 409) {
      throw const ApiException(
        'The request conflicts with the current application state.',
        statusCode: 409,
      );
    }
    if (response.statusCode == 413) {
      throw const ApiException(
        'One or more files exceed the allowed size.',
        statusCode: 413,
      );
    }
    if (response.statusCode == 429) {
      throw const ApiException(
        'Too many requests. Wait and try again.',
        statusCode: 429,
      );
    }
    if (response.statusCode >= 500) {
      throw ApiException(
        'The server is currently unavailable (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode >= 300) {
      throw ApiException(
        'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (response.body.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException();
    } on FormatException {
      throw const ApiException(
        'The server returned an unexpected response.',
      );
    }
  }
}
