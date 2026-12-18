import 'dart:io';

Future<void> openExternal(String url) async {
  if (url.isEmpty) return;
  var target = url;
  final parsed = Uri.tryParse(url);
  if (parsed == null || !parsed.hasScheme) {
    final origin = Platform.isAndroid
        ? 'http://10.0.2.2:8085'
        : 'http://127.0.0.1:8085';
    target = Uri.parse(origin).resolve(url).toString();
  }

  if (Platform.isAndroid) {
    await Process.start('am', <String>[
      'start',
      '-a',
      'android.intent.action.VIEW',
      '-d',
      target,
    ]);
  } else if (Platform.isMacOS) {
    await Process.start('open', <String>[target]);
  } else if (Platform.isWindows) {
    await Process.start('cmd', <String>['/c', 'start', '', target]);
  } else {
    await Process.start('xdg-open', <String>[target]);
  }
}
