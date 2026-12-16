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
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _authToken;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  Future<dynamic> get(String path) => _send('GET', path, () {
        final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
        return _client
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 10));
      });

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, () {
        final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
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
        final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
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
        final uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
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
    final url = '${AppConfig.apiBaseUrl}$path';
    debugPrint('[API] --> $method $url');
    try {
      final response = await request();
      debugPrint('[API] <-- ${response.statusCode} $method $path');
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      debugPrint('[API] <-- TIMEOUT $method $path');
      throw ApiException('Server request timed out. Please try again.');
    } on http.ClientException catch (e) {
      debugPrint('[API] <-- CLIENT ERROR $method $path: ${e.message}');
      throw ApiException('Unable to reach server. Check your connection.');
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
