import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'app_backend.dart';

class CloudflareApiClient {
  CloudflareApiClient({
    required String baseUrl,
    required this._auth,
    http.Client? client,
  }) : _baseUri = Uri.parse(baseUrl.replaceFirst(RegExp(r'/$'), '')),
       _client = client ?? http.Client();

  final Uri _baseUri;
  final FirebaseAuth _auth;
  final http.Client _client;
  static const _timeout = Duration(seconds: 20);

  Future<Object?> request(
    String method,
    String path, {
    Map<String, String?> query = const {},
    Object? body,
    bool authenticated = false,
    bool allowAnonymous = false,
  }) async {
    var user = _auth.currentUser;
    if (authenticated && user == null && allowAnonymous) {
      user = (await _auth.signInAnonymously()).user;
    }
    if (authenticated && user == null) {
      throw const BackendException(
        'Sign in to continue.',
        code: 'auth_required',
      );
    }

    final cleanQuery = <String, String>{
      for (final entry in query.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
    };
    final uri = _baseUri.replace(
      path: '${_baseUri.path}${path.startsWith('/') ? path : '/$path'}',
      queryParameters: cleanQuery.isEmpty ? null : cleanQuery,
    );
    final headers = <String, String>{'accept': 'application/json'};
    if (body != null) headers['content-type'] = 'application/json';
    if (user != null && authenticated) {
      headers['authorization'] = 'Bearer ${await user.getIdToken()}';
    }

    late http.Response response;
    switch (method.toUpperCase()) {
      case 'GET':
        response = await _client.get(uri, headers: headers).timeout(_timeout);
      case 'POST':
        response = await _client
            .post(
              uri,
              headers: headers,
              body: body == null ? null : jsonEncode(body),
            )
            .timeout(_timeout);
      case 'PATCH':
        response = await _client
            .patch(
              uri,
              headers: headers,
              body: body == null ? null : jsonEncode(body),
            )
            .timeout(_timeout);
      case 'PUT':
        response = await _client
            .put(
              uri,
              headers: headers,
              body: body == null ? null : jsonEncode(body),
            )
            .timeout(_timeout);
      default:
        throw ArgumentError.value(method, 'method', 'Unsupported HTTP method');
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded is Map<String, dynamic> ? decoded : null;
      throw BackendException(
        error?['message'] as String? ??
            'The server could not complete the request.',
        code: error?['code'] as String? ?? response.statusCode.toString(),
      );
    }
    return decoded;
  }
}
