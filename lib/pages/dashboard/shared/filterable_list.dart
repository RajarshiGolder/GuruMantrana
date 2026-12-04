// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import 'list_preset.dart';

/// A filter on a list: one dropdown whose options are the distinct values
/// in the list (or [options] when given).
class ListFilter<T> {
  final String label;
  final String Function(T item) valueOf;
  final List<String>? options;

  /// Extra choices matching several values, e.g. "Any risk".
  final Map<String, bool Function(String)> groups;

  const ListFilter(this.label, this.valueOf, {this.options, this.groups = const {}});

  bool matches(T item, String want) {
    final group = groups[want];
    return group == null ? valueOf(item) == want : group(valueOf(item));
  }
}

/// A sort choice. [key] returns a String, num, DateTime or bool; nulls go
/// last. [descending] is the first direction used when this sort is picked.
class ListSort<T> {
  final String label;
  final Object? Function(T item) key;
  final bool descending;

  const ListSort(this.label, this.key, {this.descending = false});
}

/// Search, filter and sort on top of any list or table. Rebuilding with new
/// [items] (e.g. from a live stream) keeps the chosen search, filters and
/// sort.
class FilterableList<T> extends StatefulWidget {
  final List<T> items;
  final String Function(T item) searchText;
  final String searchHint;
  final List<ListFilter<T>> filters;
  final List<ListSort<T>> sorts;
  final Widget Function(BuildContext context, List<T> visible) builder;

  /// Set when the list sits in a fixed-height area (e.g. a tab view): the
  /// list below the toolbar then fills the remaining height.
  final bool fillHeight;

  /// Filters a tapped card asked for; filters with other labels are cleared.
  final ListPreset? preset;

  const FilterableList({
    super.key,
    required this.items,
    required this.searchText,
    required this.builder,
    this.searchHint = 'Search',
    this.filters = const [],
    this.sorts = const [],
    this.fillHeight = false,
    this.preset,
  });

  @override
  State<FilterableList<T>> createState() => _FilterableListState<T>();
}

class _FilterableListState<T> extends State<FilterableList<T>> {
  final _search = TextEditingController();
  late final List<String?> _filterValues = List.filled(widget.filters.length, null);
  int _sort = 0;
  late bool _descending = widget.sorts.isEmpty ? false : widget.sorts.first.descending;

  @override
  void initState() {
    super.initState();
    _apply(widget.preset);
  }

  @override
  void didUpdateWidget(FilterableList<T> old) {
    super.didUpdateWidget(old);
    if (!identical(old.preset, widget.preset)) _apply(widget.preset);
  }

  void _apply(ListPreset? p) {
    if (p == null) return;
    _search.clear();
    for (var i = 0; i < widget.filters.length; i++) {
      _filterValues[i] = p[widget.filters[i].label];
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static int compareKeys(Object? a, Object? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    if (a is String && b is String) return a.toLowerCase().compareTo(b.toLowerCase());
    if (a is num && b is num) return a.compareTo(b);
    if (a is DateTime && b is DateTime) return a.compareTo(b);
    if (a is bool && b is bool) return a == b ? 0 : (a ? -1 : 1);
    return '$a'.toLowerCase().compareTo('$b'.toLowerCase());
  }

  List<T> get _visible {
    final q = _search.text.trim().toLowerCase();
    final result = widget.items.where((item) {
      if (q.isNotEmpty && !widget.searchText(item).toLowerCase().contains(q)) return false;
      for (var i = 0; i < widget.filters.length; i++) {
        final want = _filterValues[i];
        if (want != null && !widget.filters[i].matches(item, want)) return false;
      }
      return true;
    }).toList();
    if (widget.sorts.isNotEmpty) {
      final sort = widget.sorts[_sort.clamp(0, widget.sorts.length - 1)];
      result.sort((a, b) {
        final ka = sort.key(a), kb = sort.key(b);
        // Nulls stay last in both directions.
        if (ka == null || kb == null) return compareKeys(ka, kb);
        final c = compareKeys(ka, kb);
        return _descending ? -c : c;
      });
    }
    return result;
  }

  bool get _narrowed => _search.text.trim().isNotEmpty || _filterValues.any((v) => v != null);

  void _clear() => setState(() {
        _search.clear();
        for (var i = 0; i < _filterValues.length; i++) {
          _filterValues[i] = null;
        }
      });

  InputDecoration _decoration(String hint, {Widget? prefix}) => InputDecoration(
        hintText: hint,
        isDense: true,
        prefixIcon: prefix,
        filled: true,
        fillColor: AppColors.inputBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      );

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final Widget body = visible.isEmpty && widget.items.isNotEmpty
        ? Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: const Text('Nothing matches your search or filters.', style: TextStyle(color: AppColors.textSecondary)),
          )
        : widget.builder(context, visible);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: widget.fillHeight ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 260,
              child: TextField(
                controller: _search,
                decoration: _decoration(widget.searchHint, prefix: const Icon(Icons.search, size: 20, color: AppColors.textSecondary)),
                onChanged: (_) => setState(() {}),
              ),
            ),
            for (var i = 0; i < widget.filters.length; i++) _filterDropdown(i),
            if (widget.sorts.isNotEmpty) ...[
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _sort,
                  decoration: _decoration('Sort', prefix: const Icon(Icons.sort, size: 20, color: AppColors.textSecondary)),
                  items: [
                    for (var i = 0; i < widget.sorts.length; i++)
                      DropdownMenuItem(value: i, child: Text(widget.sorts[i].label, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() {
                    _sort = v ?? 0;
                    _descending = widget.sorts[_sort].descending;
                  }),
                ),
              ),
              IconButton(
                tooltip: _descending ? 'Descending (click for ascending)' : 'Ascending (click for descending)',
                onPressed: () => setState(() => _descending = !_descending),
                icon: Icon(_descending ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, size: 20),
              ),
            ],
            Text(
              _narrowed ? 'Showing ${visible.length} of ${widget.items.length}' : '${widget.items.length} total',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            if (_narrowed) TextButton(onPressed: _clear, child: const Text('Clear')),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.fillHeight) Expanded(child: body) else body,
      ],
    );
  }

  Widget _filterDropdown(int i) {
    final f = widget.filters[i];
    final value = _filterValues[i];
    final options = <String>{
      ...f.groups.keys,
      ...f.options ?? ({for (final item in widget.items) f.valueOf(item)}.where((v) => v.trim().isNotEmpty).toList()..sort()),
      ?value, // kept even when no row has it any more
    };
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<String?>(
        // A new key when the value is set from outside (a card, or Clear).
        key: ValueKey('${f.label}|$value'),
        isExpanded: true,
        initialValue: value,
        decoration: _decoration(f.label),
        items: [
          DropdownMenuItem<String?>(value: null, child: Text('All: ${f.label}', overflow: TextOverflow.ellipsis)),
          for (final o in options) DropdownMenuItem<String?>(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => setState(() => _filterValues[i] = v),
      ),
    );
  }
}
