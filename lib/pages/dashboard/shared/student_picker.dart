// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/university_admin_service.dart';

/// Picks students for a form (assigning a mentor, enrolling a section)
/// without loading every student: it shows the first [pageSize] by Student
/// ID ("Show more" adds more), searches the server by ID or name, and can
/// list only the students already ticked.
///
/// [selected] is changed in place; [onChanged] is called after each change.
class StudentPicker extends StatefulWidget {
  final Set<String> selected;
  final VoidCallback onChanged;

  /// Only students of this department are listed (null: any in scope).
  final String? departmentId;
  final double maxHeight;

  const StudentPicker({super.key, required this.selected, required this.onChanged, this.departmentId, this.maxHeight = 260});

  @override
  State<StudentPicker> createState() => _StudentPickerState();
}

enum _Mode { browse, search, selected }

class _StudentPickerState extends State<StudentPicker> {
  static const pageSize = 50;
  final _search = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  int _limit = pageSize;
  bool _descending = false;
  bool _rangeBusy = false;
  String? _rangeNote;
  bool _rangeError = false;
  _Mode _mode = _Mode.browse;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _page = UniversityAdminService().streamStudentPage(_limit);
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _found;

  @override
  void dispose() {
    _search.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _find() {
    final t = _search.text.trim();
    final found = t.isEmpty ? null : UniversityAdminService().searchStudents(t);
    setState(() {
      _found = found;
      _mode = t.isEmpty ? _Mode.browse : _Mode.search;
    });
  }

  void _showSelected() {
    final found = UniversityAdminService().studentsByIds(widget.selected);
    setState(() {
      _found = found;
      _mode = _Mode.selected;
    });
  }

  void _toggleSort() => setState(() {
        _descending = !_descending;
        _mode = _Mode.browse;
        _page = UniversityAdminService().streamStudentPage(_limit, descending: _descending);
      });

  /// Ticks every student whose ID is in the typed range, then lists the
  /// ticked students so the selection can be checked before saving.
  Future<void> _selectRange() async {
    setState(() {
      _rangeBusy = true;
      _rangeNote = null;
    });
    try {
      final docs = (await UniversityAdminService().studentsInIdRange(_from.text, _to.text)).where((d) => _keep(d.data())).toList();
      final before = widget.selected.length;
      widget.selected.addAll(docs.map((d) => d.id));
      final added = widget.selected.length - before;
      widget.onChanged();
      if (!mounted) return;
      setState(() {
        _rangeError = docs.isEmpty;
        _rangeNote = docs.isEmpty
            ? 'No students have an ID in this range.'
            : '${docs.length} student(s) in this range; $added newly ticked.';
      });
      if (docs.isNotEmpty) _showSelected();
    } catch (e) {
      if (mounted) {
        setState(() {
          _rangeError = true;
          _rangeNote = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _rangeBusy = false);
    }
  }

  void _clearSelection() {
    widget.selected.clear();
    widget.onChanged();
    setState(() {
      _mode = _Mode.browse;
      _rangeNote = null;
    });
  }

  InputDecoration _box(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: AppColors.inputBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
      );

  Widget _rangeRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Select by Student ID range', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(child: TextField(controller: _from, decoration: _box('From ID, e.g. 0242310005101400'), style: const TextStyle(fontSize: 13))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('–')),
            Expanded(
              child: TextField(
                controller: _to,
                decoration: _box('To ID, e.g. 0242310005101450'),
                style: const TextStyle(fontSize: 13),
                onSubmitted: (_) => _selectRange(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _rangeBusy ? null : _selectRange,
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14)),
              child: _rangeBusy
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Select range', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        if (_rangeNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_rangeNote!, style: TextStyle(fontSize: 12, color: _rangeError ? Colors.red.shade700 : Colors.green.shade800)),
          ),
      ],
    );
  }

  bool _keep(Map<String, dynamic> d) =>
      d['archived'] != true && (widget.departmentId == null || d['departmentId'] == widget.departmentId);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _search,
          onSubmitted: (_) => _find(),
          onChanged: (v) {
            if (v.trim().isEmpty && _mode == _Mode.search) setState(() => _mode = _Mode.browse);
          },
          decoration: InputDecoration(
            hintText: 'Find by student ID or name (press Enter)',
            isDense: true,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 18), tooltip: 'Find', onPressed: _find),
            filled: true,
            fillColor: AppColors.inputBackground,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
          ),
        ),
        const SizedBox(height: 8),
        _rangeRow(),
        const SizedBox(height: 6),
        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ChoiceChip(
            label: const Text('Browse'),
            selected: _mode == _Mode.browse,
            onSelected: (_) => setState(() {
              _mode = _Mode.browse;
              _search.clear();
            }),
          ),
          ChoiceChip(
            label: Text('Selected (${widget.selected.length})'),
            selected: _mode == _Mode.selected,
            onSelected: widget.selected.isEmpty ? null : (_) => _showSelected(),
          ),
          TextButton.icon(
            onPressed: _toggleSort,
            icon: Icon(_descending ? Icons.arrow_downward : Icons.arrow_upward, size: 16),
            label: Text(_descending ? 'Student ID: high to low' : 'Student ID: low to high', style: const TextStyle(fontSize: 12)),
          ),
          if (widget.selected.isNotEmpty)
            TextButton(onPressed: _clearSelection, child: const Text('Clear selection', style: TextStyle(fontSize: 12))),
        ]),
        const SizedBox(height: 6),
        Container(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
          child: _mode == _Mode.browse ? _browse() : _results(),
        ),
      ],
    );
  }

  Widget _browse() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _page,
        builder: (context, snap) {
          if (snap.hasError) return Padding(padding: const EdgeInsets.all(16), child: Text('Could not load students: ${snap.error}'));
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(16), child: SkeletonList(rows: 3, cards: false));
          final docs = snap.data!.docs.where((d) => _keep(d.data())).toList();
          final more = snap.data!.size >= _limit;
          return _list(docs, footer: more
              ? TextButton(
                  onPressed: () => setState(() {
                    _limit += pageSize;
                    _page = UniversityAdminService().streamStudentPage(_limit, descending: _descending);
                  }),
                  child: Text('Show $pageSize more (or find a student above)'),
                )
              : null);
        },
      );

  Widget _results() => FutureBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        future: _found,
        builder: (context, snap) {
          if (snap.hasError) return Padding(padding: const EdgeInsets.all(16), child: Text('Search failed: ${snap.error}'));
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(16), child: SkeletonList(rows: 3, cards: false));
          final docs = snap.data!.where((d) => _mode == _Mode.selected || _keep(d.data())).toList();
          if (docs.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _mode == _Mode.selected ? 'No students selected.' : 'No student\'s ID or name starts with "${_search.text.trim()}".',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          return _list(docs);
        },
      );

  Widget _list(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {Widget? footer}) {
    if (docs.isEmpty && footer == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No students here yet.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    // CheckboxListTile needs a Material ancestor to paint.
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final d in docs)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.accent,
              checkColor: AppColors.textPrimary,
              value: widget.selected.contains(d.id),
              title: Text('${d.data()['fullName'] ?? 'Unknown'}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: Text(
                'ID: ${d.data()['studentId'] ?? '-'} • ${d.data()['assignedMentorName'] == null ? 'Unassigned' : 'Mentor: ${d.data()['assignedMentorName']}'}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              onChanged: (on) {
                setState(() => on == true ? widget.selected.add(d.id) : widget.selected.remove(d.id));
                widget.onChanged();
              },
            ),
          ?footer,
        ],
      ),
    );
  }
}
