import 'dart:html' as html;

Future<void> openExternal(String url) async {
  if (url.isEmpty) return;
  html.window.open(url, '_blank', 'noopener,noreferrer');
}
