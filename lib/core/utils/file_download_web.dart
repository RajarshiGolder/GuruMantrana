import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

void downloadTextFile(String filename, String content, {String mimeType = 'text/csv'}) {
  final blob = web.Blob(
    <web.BlobPart>[utf8.encode(content).toJS].toJS,
    web.BlobPropertyBag(type: '$mimeType;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}
