import 'api_types.dart';

Uri resolveApiUrl(String url) => Uri.parse(url);

Future<ApiResponse> sendApiRequest(
  String method,
  String url, {
  Map<String, String>? headers,
  String? body,
}) {
  throw UnsupportedError('No API transport is available for this platform.');
}
