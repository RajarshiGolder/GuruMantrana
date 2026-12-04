// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/models/attention.dart';

/// Filters a card asks a list to start with, e.g. {'Risk': 'High risk'}.
/// Each tap makes a new object, so tapping the same card again re-applies it.
class ListPreset {
  final Map<String, String> filters;
  ListPreset(this.filters);

  String? operator [](String label) => filters[label];
  bool get isEmpty => filters.isEmpty;

  /// e.g. "Risk: High risk".
  String get text => filters.entries.map((e) => '${e.key}: ${e.value}').join(', ');
}

/// Filter labels shared by cards, lists and tables.
class PresetKey {
  static const risk = 'Risk';
  static const mentor = 'Mentor assignment';
  static const status = 'Status';
  static const department = 'Department';
  static const activity = 'Activity';

  static const assigned = 'Assigned';
  static const unassigned = 'Unassigned';

  /// Every risk level at once.
  static const anyRisk = 'Any risk';

  static String level(String level) => AttentionLevel.label(level);
}

/// Extra choices in a filter that match more than one value.
class FilterGroups {
  static bool _atRisk(String v) => [for (final l in AttentionLevel.all) AttentionLevel.label(l)].contains(v);
  static const Map<String, bool Function(String)> risk = {PresetKey.anyRisk: _atRisk};
}

/// Lets any card open a dashboard page by its sidebar name, with filters.
/// The dashboard registers its pages here.
class DashboardNav {
  static void Function(String label)? _open;
  static Set<String> _pages = const {};
  static String? _pendingPage;
  static ListPreset? _pending;

  static void register(void Function(String label) open, Iterable<String> pages) {
    _open = open;
    _pages = pages.toSet();
  }

  static void clear() {
    _open = null;
    _pages = const {};
    _pendingPage = null;
    _pending = null;
  }

  static bool has(String page) => _pages.contains(page);

  static void open(String page, [Map<String, String> filters = const {}]) {
    if (!has(page)) return;
    _pendingPage = page;
    _pending = ListPreset(filters);
    _open?.call(page);
  }

  /// The first page of [pages] this user has, as a tap action (null if none).
  static VoidCallback? tap(List<String> pages, [Map<String, String> filters = const {}]) {
    final page = pages.where(has).firstOrNull;
    return page == null ? null : () => open(page, filters);
  }

  /// The student list this user has, filtered.
  static VoidCallback? students([Map<String, String> filters = const {}]) =>
      tap(const ['Student Management', 'My Students', 'User Management'], {...filters, if (filters.isEmpty) '_': 'students'});

  /// Called once by a page when it opens: the filters meant for it.
  static ListPreset? take(String page) {
    if (_pendingPage != page) return null;
    final p = _pending;
    _pendingPage = null;
    _pending = null;
    return p == null || p.isEmpty ? null : p;
  }
}
