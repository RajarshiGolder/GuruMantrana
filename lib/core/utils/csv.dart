/// Builds CSV text: values containing a comma, quote or line break are
/// quoted, and quotes are doubled. Starts with a byte-order mark so Excel
/// opens non-English names correctly.
String toCsv(List<String> header, List<List<Object?>> rows) {
  String cell(Object? v) {
    var s = v == null ? '' : '$v';
    // Stop spreadsheet apps from running a cell as a formula.
    if (s.isNotEmpty && '=+-@'.contains(s[0]) && double.tryParse(s) == null) s = "'$s";
    final needsQuotes = s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r');
    return needsQuotes ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final lines = [header, ...rows].map((r) => r.map(cell).join(','));
  return '﻿${lines.join('\r\n')}\r\n';
}

/// Reads CSV text into rows of cells. Handles quoted cells (with commas,
/// doubled quotes and line breaks inside), CRLF or LF line endings and a
/// leading byte-order mark. Blank lines are skipped and cells are trimmed.
List<List<String>> parseCsv(String text) {
  if (text.startsWith('﻿')) text = text.substring(1);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var inQuotes = false;

  void endCell() {
    row.add(cell.toString().trim());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.isNotEmpty)) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        cell.write(ch);
      }
    } else if (ch == '"') {
      inQuotes = true;
    } else if (ch == ',') {
      endCell();
    } else if (ch == '\n' || ch == '\r') {
      if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else {
      cell.write(ch);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}
