import 'dart:async';
import 'dart:html' as html;

import 'api_types.dart';

Uri resolveApiUrl(String url) {
  final target = Uri.tryParse(url);
  if (target != null && target.hasScheme) return target;
  return Uri.base.resolve(url);
}

Future<ApiResponse> sendApiRequest(
  String method,
  String url, {
  Map<String, String>? headers,
  String? body,
}) async {
  final request = html.HttpRequest();
  request.open(method, url);
  // Atlas API routes allow wildcard CORS and use Bearer tokens rather than
  // credentialed cross-origin cookies. Credentialed requests would be rejected
  // by browsers when Access-Control-Allow-Origin is `*`.
  request.withCredentials = false;
  (headers ?? const <String, String>{}).forEach(request.setRequestHeader);

  final completed = request.onLoadEnd.first;
  request.send(body);
  await completed;

  if (request.status == null || request.status == 0) {
    throw const ApiException('Could not connect to the Atlas server.');
  }
  return ApiResponse(
    request.status!,
    request.responseText ?? '',
    <String, String>{},
  );
}
