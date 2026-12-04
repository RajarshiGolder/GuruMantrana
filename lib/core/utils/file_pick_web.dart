import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'file_pick.dart';

Future<PickedTextFile?> pickTextFile({String accept = '.csv,text/csv'}) {
  final completer = Completer<PickedTextFile?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept
    ..style.display = 'none';
  web.document.body?.append(input);

  void finish(PickedTextFile? result) {
    if (!completer.isCompleted) completer.complete(result);
    input.remove();
  }

  input.onchange = (web.Event _) {
    final file = input.files?.item(0);
    if (file == null) {
      finish(null);
      return;
    }
    final reader = web.FileReader();
    reader.onload = (web.Event _) {
      finish(PickedTextFile(file.name, (reader.result as JSString?)?.toDart ?? ''));
    }.toJS;
    reader.onerror = (web.Event _) {
      if (!completer.isCompleted) completer.completeError(Exception('Could not read "${file.name}".'));
      input.remove();
    }.toJS;
    reader.readAsText(file);
  }.toJS;
  // Closing the chooser without picking fires "cancel" in modern browsers.
  input.addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
  input.click();
  return completer.future;
}
