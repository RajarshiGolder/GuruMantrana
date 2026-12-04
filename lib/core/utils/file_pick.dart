import 'file_pick_stub.dart' if (dart.library.js_interop) 'file_pick_web.dart' as impl;

/// A text file the user picked.
class PickedTextFile {
  final String name;
  final String text;
  const PickedTextFile(this.name, this.text);
}

/// Opens the browser's file chooser and reads the chosen file as text.
/// Returns null when nothing was chosen.
Future<PickedTextFile?> pickTextFile({String accept = '.csv,text/csv'}) => impl.pickTextFile(accept: accept);
