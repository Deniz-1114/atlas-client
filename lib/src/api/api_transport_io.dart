import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_types.dart';

Uri resolveApiUrl(String url) {
  final target = Uri.tryParse(url);
  if (target != null && target.hasScheme) return target;

  // Android emulators reach the host machine through 10.0.2.2. Desktop
  // builds use loopback; both can be overridden with ATLAS_SERVER_URL.
  final origin = Platform.isAndroid
      ? 'http://10.0.2.2:8085'
      : 'http://127.0.0.1:8085';
  return Uri.parse(origin).resolve(url);
}

Future<ApiResponse> sendApiRequest(
  String method,
  String url, {
  Map<String, String>? headers,
  String? body,
}) async {
  final target = resolveApiUrl(url);
  final client = HttpClient();
  try {
    final request = await client
        .openUrl(method, target)
        .timeout(const Duration(seconds: 20));
    (headers ?? const <String, String>{}).forEach(request.headers.set);
    if (body != null) request.write(body);

    final response = await request.close().timeout(const Duration(seconds: 20));
    final bytes = await response
        .fold<List<int>>(<int>[], (previous, chunk) => previous..addAll(chunk))
        .timeout(const Duration(seconds: 20));
    final responseHeaders = <String, String>{};
    response.headers.forEach((name, values) {
      responseHeaders[name] = values.join(', ');
    });
    return ApiResponse(
      response.statusCode,
      utf8.decode(bytes),
      responseHeaders,
    );
  } finally {
    client.close(force: true);
  }
}
