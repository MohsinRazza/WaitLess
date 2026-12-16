import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = _normalizeBaseUrl(baseUrl ?? AppConfig.apiBaseUrl);

  final http.Client _client;
  String _baseUrl;
  String? _authToken;

  String get baseUrl => _baseUrl;

  void setBaseUrl(String url) {
    _baseUrl = _normalizeBaseUrl(url);
  }

  void setAuthToken(String? token) {
    _authToken = token;
  }

  static String _normalizeBaseUrl(String raw) {
    var url = raw.trim();
    if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  /// Pings `/actuator/health` on the configured server host to verify reachability.
  Future<void> testServerHealth([String? overrideApiBaseUrl]) async {
    final apiUrl = _normalizeBaseUrl(overrideApiBaseUrl ?? _baseUrl);
    final rootUrl = apiUrl.endsWith('/api')
        ? apiUrl.substring(0, apiUrl.length - 4)
        : apiUrl;
    final uri = Uri.parse('$rootUrl/actuator/health');
    debugPrint('[API] --> GET $uri');
    try {
      final response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));
      debugPrint('[API] <-- ${response.statusCode} /actuator/health');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }
      throw ApiException(
        'Server responded with status ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Timed out reaching $rootUrl. Check Wi-Fi/Firewall or run adb reverse.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Cannot reach $rootUrl (${e.message})');
    } catch (_) {
      throw ApiException('Cannot reach $rootUrl');
    }
  }

  Future<dynamic> get(String path) => _send('GET', path, () {
        final uri = Uri.parse('$_baseUrl$path');
        return _client
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 10));
      });

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, () {
        final uri = Uri.parse('$_baseUrl$path');
        return _client
            .post(
              uri,
              headers: _headers,
              body: body != null ? jsonEncode(body) : null,
            )
            .timeout(const Duration(seconds: 10));
      });

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) =>
      _send('PUT', path, () {
        final uri = Uri.parse('$_baseUrl$path');
        return _client
            .put(
              uri,
              headers: _headers,
              body: body != null ? jsonEncode(body) : null,
            )
            .timeout(const Duration(seconds: 10));
      });

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, () {
        final uri = Uri.parse('$_baseUrl$path');
        return _client
            .patch(
              uri,
              headers: _headers,
              body: body != null ? jsonEncode(body) : null,
            )
            .timeout(const Duration(seconds: 10));
      });

  Future<dynamic> _send(
    String method,
    String path,
    Future<http.Response> Function() request,
  ) async {
    final url = '$_baseUrl$path';
    debugPrint('[API] --> $method $url');
    try {
      final response = await request();
      debugPrint('[API] <-- ${response.statusCode} $method $path');
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      debugPrint('[API] <-- TIMEOUT $method $path');
      throw ApiException(
        'Server timed out ($_baseUrl). Tap the Server icon on Login to check URL.',
      );
    } on http.ClientException catch (e) {
      debugPrint('[API] <-- CLIENT ERROR $method $path: ${e.message}');
      throw ApiException(
        'Cannot reach server ($_baseUrl). Check Spring Boot / Wi-Fi IP or run adb reverse.',
      );
    } catch (e) {
      debugPrint('[API] <-- ERROR $method $path: $e');
      throw ApiException('Network error. Please try again.');
    }
  }

  dynamic _handleResponse(http.Response response) {
    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        body = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final message = (body is Map && body['message'] != null)
        ? body['message'].toString()
        : 'Request failed (${response.statusCode})';
    throw ApiException(message, statusCode: response.statusCode);
  }
}
