import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> firebaseLogin(String idToken) async {
    return _post('/auth/firebase', {'id_token': idToken});
  }

  Future<Map<String, dynamic>> me(String sessionToken) async {
    return _get('/me', sessionToken);
  }

  Future<Map<String, dynamic>> logout(String sessionToken) async {
    return _post('/auth/logout', null, sessionToken);
  }

  Future<Map<String, dynamic>> _get(String path, String sessionToken) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _headers(sessionToken),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic>? body, [
    String? sessionToken,
  ]) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: _headers(sessionToken),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(response);
  }

  Map<String, String> _headers(String? sessionToken) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (sessionToken != null) 'Authorization': 'Bearer $sessionToken',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(response.statusCode, 'Respons backend tidak valid.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    final message = payload['message'];
    throw ApiException(
      response.statusCode,
      message is String && message.isNotEmpty
          ? message
          : 'Permintaan tidak dapat diproses.',
    );
  }
}
