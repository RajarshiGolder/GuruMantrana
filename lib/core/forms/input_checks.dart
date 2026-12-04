import 'package:flutter/services.dart';

/// Bangladeshi mobile numbers. People type 11 digits starting with "01";
/// the "+88" is added by the app, so numbers are saved as +8801XXXXXXXXX.
class BdPhone {
  static const prefix = '+88';
  static final _local = RegExp(r'^01\d{9}$');

  /// The 11 digits to show in the box, from any saved or imported form
  /// (+8801…, 8801…, 01…, or 1… when a spreadsheet dropped the first 0).
  static String local(Object? raw) {
    var d = '${raw ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length == 13 && d.startsWith('880')) d = d.substring(2);
    if (d.length == 10 && d.startsWith('1')) d = '0$d';
    return d;
  }

  static bool isValid(Object? raw) => _local.hasMatch(local(raw));

  /// What is saved: "+8801…", or an empty text when nothing was typed.
  static String save(Object? raw) {
    final d = local(raw);
    return d.isEmpty ? '' : '$prefix$d';
  }

  static String? problem(String? v, {bool required = false, String label = 'Phone number'}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    return isValid(t) ? null : 'Enter 11 digits starting with 01.';
  }
}

/// Checks for one typed value. Each returns a short message, or null when
/// the value is fine.
class Check {
  static final _email = RegExp(r"^[A-Za-z0-9._%+'-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$");
  static final _name = RegExp(r"^[\p{L}\p{M}][\p{L}\p{M} .,'’()-]*$", unicode: true);
  static final _code = RegExp(r'^[A-Za-z0-9][A-Za-z0-9 ._/-]*$');

  static String? text(String? v, String label, {bool required = true, int max = 300}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    return t.length > max ? '$label is too long (at most $max characters).' : null;
  }

  /// A person's name: letters, spaces, dots and hyphens; no digits.
  static String? name(String? v, {String label = 'Name', bool required = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    if (t.length < 2) return '$label is too short.';
    return _name.hasMatch(t) ? null : 'Use letters only, no numbers or symbols.';
  }

  static String? email(String? v, {String label = 'Email', bool required = true}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    return _email.hasMatch(t) ? null : 'Enter a valid email, e.g. name@example.com.';
  }

  /// An ID or code: letters, digits and - _ . /
  static String? code(String? v, {String label = 'ID', bool required = true, int min = 1}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    if (!_code.hasMatch(t)) return 'Use letters, numbers and - only.';
    return t.length < min ? '$label needs at least $min characters.' : null;
  }

  static String? digits(String? v, {String label = 'Number', bool required = false}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    return RegExp(r'^\d+$').hasMatch(t) ? null : 'Use digits only.';
  }

  static String? number(String? v, {String label = 'Number', bool required = false, num? min, num? max, bool whole = false}) {
    final t = (v ?? '').trim().replaceAll(',', '');
    if (t.isEmpty) return required ? '$label is required.' : null;
    final n = whole ? int.tryParse(t) : num.tryParse(t);
    if (n == null) return whole ? 'Enter a whole number.' : 'Enter a number.';
    if (min != null && max != null && (n < min || n > max)) return 'Must be between $min and $max.';
    if (min != null && n < min) return min == 0 ? 'Cannot be negative.' : 'Must be at least $min.';
    if (max != null && n > max) return 'Must be at most $max.';
    return null;
  }

  static String? link(String? v, {String label = 'Link', bool required = false}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return required ? '$label is required.' : null;
    final u = Uri.tryParse(t);
    return u != null && (u.scheme == 'https' || u.scheme == 'http') && u.host.contains('.') ? null : 'Enter a full link starting with https://';
  }

  /// The first message in [problems], for forms that show one warning line.
  static String? first(Iterable<String?> problems) => problems.where((p) => p != null).firstOrNull;
}

/// What can be typed at all.
class Typing {
  static final phone = <TextInputFormatter>[_PhonePaste(), LengthLimitingTextInputFormatter(11)];
  static final digits = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];
  static final decimal = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
  static final money = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
  static final signed = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.+\-−]'))];
  static final name = <TextInputFormatter>[FilteringTextInputFormatter.deny(RegExp(r'[0-9]'))];
}

/// Keeps digits only; a pasted "+8801…" becomes "01…".
class _PhonePaste extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length >= 13 && d.startsWith('8801')) d = d.substring(2);
    if (d == newValue.text) return newValue;
    return TextEditingValue(text: d, selection: TextSelection.collapsed(offset: d.length));
  }
}
