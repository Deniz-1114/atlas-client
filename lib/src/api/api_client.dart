import 'dart:convert';

import 'api_transport.dart';
import 'api_types.dart';

export 'api_types.dart';

class ApiClient {
  ApiClient({this.baseUrl = '', this.adminToken = '', this.sessionToken = ''});

  static String validateBaseUrl(String value) {
    final url = value.trim();
    if (url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException(
        'Use a complete URL, including http:// or https://.',
      );
    }
    return url;
  }

  final String baseUrl;
  final String adminToken;
  final String sessionToken;

  Map<String, String> get _headers => <String, String>{
    'Accept': 'application/json',
    if (adminToken.isNotEmpty) 'X-Atlas-Token': adminToken,
    if (sessionToken.isNotEmpty) 'Authorization': 'Bearer $sessionToken',
  };

  Uri buildUrl(String path, [Map<String, dynamic>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = baseUrl.isEmpty
        ? Uri(path: cleanPath)
        : Uri.parse(baseUrl).resolve(cleanPath);
    if (query == null || query.isEmpty) return uri;
    return uri.replace(
      queryParameters: query.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      ),
    );
  }

  Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? jsonBody,
  }) {
    final headers = Map<String, String>.from(_headers);
    if (jsonBody != null) headers['Content-Type'] = 'application/json';
    return sendApiRequest(
      method,
      buildUrl(path, query).toString(),
      headers: headers,
      body: jsonBody == null ? null : jsonEncode(jsonBody),
    );
  }

  Future<dynamic> jsonRequest(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? jsonBody,
  }) async {
    final response = await request(
      method,
      path,
      query: query,
      jsonBody: jsonBody,
    );
    if (!response.ok) {
      throw ApiException(_errorMessage(response), response.statusCode);
    }
    if (response.body.trim().isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw ApiException('The server returned an invalid response.');
    }
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final value = await jsonRequest('GET', path, query: query);
    if (value is List) return value;
    if (value is Map) {
      for (final key in <String>[
        'items',
        'results',
        'channels',
        'stations',
        'videos',
      ]) {
        final nested = value[key];
        if (nested is List) return nested;
      }
    }
    return const <dynamic>[];
  }

  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final value = await jsonRequest('GET', path, query: query);
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ApiException('Expected a JSON object from the server.');
  }

  Future<Map<String, dynamic>> postMap(
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final value = await jsonRequest(
      'POST',
      path,
      query: query,
      jsonBody: body ?? const <String, dynamic>{},
    );
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{'status': 'ok'};
  }

  String absoluteUrl(String path) {
    if (baseUrl.isEmpty) return resolveApiUrl(path).toString();
    return Uri.parse(baseUrl).resolve(path).toString();
  }

  /// Adds the Atlas session to URLs handled by Atlas without exposing it to
  /// third-party stream providers.
  String authenticatedPlaybackUrl(String url) {
    if (sessionToken.isEmpty || url.isEmpty) return url;
    final uri = Uri.tryParse(url);
    if (uri == null) return url;

    final base = Uri.tryParse(baseUrl);
    final isRelative = !uri.hasScheme && uri.host.isEmpty;
    final isAtlasOrigin =
        base != null &&
        base.hasScheme &&
        uri.hasScheme &&
        uri.scheme == base.scheme &&
        uri.host == base.host &&
        uri.port == base.port;
    if (!isRelative && !isAtlasOrigin) return url;

    return uri
        .replace(
          queryParameters: <String, String>{
            ...uri.queryParameters,
            'token': sessionToken,
          },
        )
        .toString();
  }

  static String _errorMessage(ApiResponse response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] != null) {
        return decoded['error'].toString();
      }
    } on FormatException {
      // Use the status below when the response is not JSON.
    }
    if (response.body.trim().isNotEmpty && response.body.length < 180) {
      return response.body.trim();
    }
    return 'Server request failed (${response.statusCode}).';
  }
}
