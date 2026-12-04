import 'file_download_stub.dart' if (dart.library.js_interop) 'file_download_web.dart' as impl;

/// Saves [content] as a file named [filename] (the browser's download).
void downloadTextFile(String filename, String content, {String mimeType = 'text/csv'}) =>
    impl.downloadTextFile(filename, content, mimeType: mimeType);
