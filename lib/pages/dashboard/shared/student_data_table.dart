import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/data/live_query_cache.dart';
import '../../../core/services/mentoring_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/inactivity.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/models/mentoring_score.dart';
import '../../../core/models/student_figures.dart';
import '../../../core/session/app_session.dart';
import '../../../core/utils/csv.dart';
import '../../../core/utils/file_download.dart';
import 'student_profile_dialog.dart';
import 'list_preset.dart';

/// A column of the student table.
class _Col {
  final String label;
  final double width;
  final String Function(_Row r) text;

  /// Sort / compare value (String, num or DateTime); defaults to [text].
  final Object? Function(_Row r)? value;
  final Color? Function(_Row r)? color;
  final bool numeric;

  /// A fixed set of values (risk, batch, mentor…): filtered with a dropdown
  /// of the values in the table instead of by typing.
  final bool category;

  /// Extra dropdown choices that match several values.
  final Map<String, bool Function(String)> groups;

  const _Col(this.label, this.width, this.text, {this.value, this.color, this.numeric = false, this.category = false, this.groups = const {}});

  Object? sortKey(_Row r) => value == null ? text(r) : value!(r);
}

class _Row {
  final String id;
  final Map<String, dynamic> d;
  final int meetings;
  final int proctorRecords;
  _Row(this.id, this.d, this.meetings, this.proctorRecords);
  String s(String k) {
    final v = d[k];
    final t = v == null ? '' : '$v'.trim();
    return t.isEmpty ? '—' : t;
  }
}

/// Every detail of many students at once (like a university ERP sheet):
/// sort by clicking a column, filter with the box under each column, search
/// everything, export what is shown to Excel (CSV).
///
/// [finance] adds the fee and family contact columns (for people who see the
/// full profile: mentors, coordinators, heads, admins, the Proctor).
class StudentDataTable extends StatefulWidget {
  final List<MapEntry<String, Map<String, dynamic>>> students;
  final bool finance;
  final String exportName;
  final double height;

  /// Extra columns shown after the name (label, text for a student doc id),
  /// e.g. the grade in a course section.
  final List<(String, String Function(String studentDocId))> extra;

  /// Filters a tapped card asked for.
  final ListPreset? preset;

  const StudentDataTable({
    super.key,
    this.preset,
    required this.students,
    this.finance = true,
    this.exportName = 'students',
    this.height = 560,
    this.extra = const [],
  });

  @override
  State<StudentDataTable> createState() => _StudentDataTableState();
}

class _StudentDataTableState extends State<StudentDataTable> {
  final _search = TextEditingController();
  late List<_Col> _cols = _columns();
  late List<TextEditingController> _filters = [for (final _ in _cols) TextEditingController()];
  int _sort = 1; // Student ID
  bool _descending = false;
  final _hScroll = ScrollController();

  // Completed meetings and proctor records per student, loaded once.
  Map<String, int> _meetings = const {};
  Map<String, int> _proctor = const {};

  @override
  void initState() {
    super.initState();
    _apply(widget.preset);
    _loadCounts();
  }

  @override
  void didUpdateWidget(StudentDataTable old) {
    super.didUpdateWidget(old);
    if (old.finance != widget.finance) {
      for (final c in _filters) {
        c.dispose();
      }
      _cols = _columns();
      _filters = [for (final _ in _cols) TextEditingController()];
    }
    if (!identical(old.preset, widget.preset)) _apply(widget.preset);
  }

  void _apply(ListPreset? p) {
    if (p == null) return;
    _search.clear();
    for (var i = 0; i < _cols.length; i++) {
      _filters[i].text = p[_cols[i].label] ?? (_cols[i].label == 'Mentor' ? p[PresetKey.mentor] : null) ?? '';
    }
  }

  StreamSubscription<List<MentoringMeeting>>? _meetingSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _proctorSub;

  /// Counts come from shared live queries (see LiveQueryCache): the meetings
  /// list other pages already use, and the (small) set of proctor records.
  /// Opening the table again costs no extra reads.
  void _loadCounts() {
    final uni = AppSession().universityId;
    if (uni == null) return;
    _meetingSub = MentoringService().streamMeetings().listen((meetings) {
      final m = <String, int>{};
      for (final x in meetings) {
        if (x.status == MeetingStatus.completed) m[x.studentDocId] = (m[x.studentDocId] ?? 0) + 1;
      }
      if (mounted) setState(() => _meetings = m);
    }, onError: (_) {});
    _proctorSub = LiveQueryCache()
        .share(
          'scoreEvents|proctor|$uni',
          () => FirebaseFirestore.instance
              .collection('scoreEvents')
              .where('universityId', isEqualTo: uni)
              .where('category', isEqualTo: ScoreCategory.proctorRecord)
              .snapshots(),
        )
        .listen((s) {
      final m = <String, int>{};
      for (final d in s.docs) {
        final id = '${d.data()['studentDocId'] ?? ''}';
        m[id] = (m[id] ?? 0) + 1;
      }
      if (mounted) setState(() => _proctor = m);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _meetingSub?.cancel();
    _proctorSub?.cancel();
    _search.dispose();
    for (final c in _filters) {
      c.dispose();
    }
    _hScroll.dispose();
    super.dispose();
  }

  List<_Col> _columns() {
    String money(double? v) => v == null ? '—' : StudentFigures.format(v);
    return [
      _Col('Action', 92, (_) => ''),
      _Col('Student ID', 130, (r) => r.s('studentId')),
      _Col('Name', 200, (r) => r.s('fullName')),
      for (final (label, text) in widget.extra) _Col(label, 130, (r) => text(r.id), category: label == 'Grade' || label == 'Section'),
      _Col('Department', 150, (r) => r.s('department'), category: true),
      _Col('Program', 170, (r) => r.s('program'), category: true),
      _Col('Batch', 100, (r) => r.s('batch'), category: true),
      _Col('Semester', 110, (r) => r.s('currentSemester'), category: true),
      _Col('CGPA', 70, (r) => StudentFigures.format(StudentFigures.cgpa(r.d)), value: (r) => StudentFigures.cgpa(r.d), numeric: true,
          color: (r) => (StudentFigures.cgpa(r.d) ?? 4) < 2.5 ? Colors.red : null),
      _Col('Credits', 80, (r) => StudentFigures.format(StudentFigures.creditsCompleted(r.d)), value: (r) => StudentFigures.creditsCompleted(r.d), numeric: true),
      if (widget.finance)
        _Col('Fee Due', 90, (r) => money(StudentFigures.feeDue(r.d)), value: (r) => StudentFigures.feeDue(r.d), numeric: true,
            color: (r) => (StudentFigures.feeDue(r.d) ?? 0) > 0 ? Colors.deepOrange : null),
      _Col('Risk', 140, (r) => AttentionLevel.label(effectiveAttentionLevel(r.d)),
          value: (r) => AttentionLevel.rank(effectiveAttentionLevel(r.d)), color: (r) => AttentionLevel.color(effectiveAttentionLevel(r.d)),
          category: true, groups: FilterGroups.risk),
      _Col('Score', 70, (r) => MentoringScore.format(MentoringScore.of(r.d)), value: (r) => MentoringScore.of(r.d), numeric: true,
          color: (r) => MentoringScore.color(MentoringScore.of(r.d))),
      _Col('Mentor', 170, (r) => r.s('assignedMentorName'), category: true, groups: {
        PresetKey.assigned: (v) => v != '—',
        PresetKey.unassigned: (v) => v == '—',
      }),
      _Col('Meetings', 85, (r) => '${r.meetings}', value: (r) => r.meetings, numeric: true),
      _Col('Proctorial', 90, (r) => '${r.proctorRecords}', value: (r) => r.proctorRecords, numeric: true,
          color: (r) => r.proctorRecords > 0 ? Colors.deepOrange : null),
      _Col('Status', 130, (r) => r.s('studentStatus') == '—' ? 'Active' : r.s('studentStatus'), category: true),
      _Col('Activity', 160, (r) => Inactivity.label(r.d), category: true, groups: const {Inactivity.anyInactive: Inactivity.isInactive},
          value: (r) => Inactivity.days(r.d), color: (r) => Inactivity.isInactive(Inactivity.label(r.d)) ? Colors.red : null),
      _Col('ID Expiry', 105, (r) => StudentFigures.date(StudentFigures.idExpiry(r.d)), value: (r) => StudentFigures.idExpiry(r.d),
          color: (r) => (StudentFigures.idExpiry(r.d)?.isBefore(DateTime.now()) ?? false) ? Colors.red : null),
      _Col('Email', 220, (r) => r.s('email')),
      _Col('Mobile', 130, (r) => r.s('contactNumber')),
      if (widget.finance) ...[
        _Col('Father Mobile', 130, (r) => r.s('fatherContact')),
        _Col('Mother Mobile', 130, (r) => r.s('motherContact')),
      ],
    ];
  }

  List<_Row> get _rows => [
        for (final e in widget.students) _Row(e.key, e.value, _meetings[e.key] ?? 0, _proctor[e.key] ?? 0),
      ];

  List<_Row> get _visible {
    final q = _search.text.trim().toLowerCase();
    final list = _rows.where((r) {
      if (q.isNotEmpty && !_cols.any((c) => c.text(r).toLowerCase().contains(q))) return false;
      for (var i = 1; i < _cols.length; i++) {
        final c = _cols[i];
        if (c.category) {
          final want = _filters[i].text;
          if (want.isEmpty) continue;
          final group = c.groups[want];
          if (group == null ? c.text(r) != want : !group(c.text(r))) return false;
          continue;
        }
        if (!matchesColumnFilter(_filters[i].text, text: c.text(r), value: c.sortKey(r))) return false;
      }
      return true;
    }).toList();
    final col = _cols[_sort];
    list.sort((a, b) {
      final ka = col.sortKey(a), kb = col.sortKey(b);
      final emptyA = ka == null || ka == '—', emptyB = kb == null || kb == '—';
      if (emptyA || emptyB) return emptyA == emptyB ? 0 : (emptyA ? 1 : -1); // blanks last
      final c = ka is num && kb is num
          ? ka.compareTo(kb)
          : ka is DateTime && kb is DateTime
              ? ka.compareTo(kb)
              : '$ka'.toLowerCase().compareTo('$kb'.toLowerCase());
      return _descending ? -c : c;
    });
    return list;
  }

  void _export(List<_Row> rows) {
    final cols = _cols.skip(1).toList();
    final date = DateTime.now().toIso8601String().substring(0, 10);
    downloadTextFile('guru-mantrana-${widget.exportName}-$date.csv',
        toCsv([for (final c in cols) c.label], [for (final r in rows) [for (final c in cols) c.text(r) == '—' ? '' : c.text(r)]]));
  }

  bool get _narrowed => _search.text.trim().isNotEmpty || _filters.any((f) => f.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final total = _cols.fold<double>(0, (a, c) => a + c.width);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search every column',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: AppColors.inputBackground,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                ),
              ),
            ),
            Text(_narrowed ? 'Showing ${visible.length} of ${widget.students.length}' : '${widget.students.length} students',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            if (_narrowed)
              TextButton(
                onPressed: () => setState(() {
                  _search.clear();
                  for (final f in _filters) {
                    f.clear();
                  }
                }),
                child: const Text('Clear filters'),
              ),
            OutlinedButton.icon(
              onPressed: visible.isEmpty ? null : () => _export(visible),
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('Export to Excel'),
            ),
            const Tooltip(
              message: 'Click a column title to sort. Pick from the list under a column (risk, batch, mentor…), or type in the box to filter it: '
                  'text matches anywhere, or use >, <, >=, <=, = with a number (e.g. <2.5 under CGPA, >0 under Fee Due).',
              child: Icon(Icons.help_outline, size: 18, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: widget.height,
          decoration: BoxDecoration(border: Border.all(color: AppColors.containerBorder), borderRadius: BorderRadius.circular(12), color: Colors.white),
          clipBehavior: Clip.antiAlias,
          child: Scrollbar(
            controller: _hScroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _hScroll,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: total,
                child: Column(
                  children: [
                    _header(),
                    _filterRow(),
                    const Divider(height: 1),
                    Expanded(
                      child: visible.isEmpty
                          ? const Center(child: Text('No students match.', style: TextStyle(color: AppColors.textSecondary)))
                          : ListView.builder(
                              itemCount: visible.length,
                              itemExtent: 40,
                              itemBuilder: (context, i) => _row(visible[i], i),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header() => Container(
        color: AppColors.background,
        height: 40,
        child: Row(
          children: [
            for (var i = 0; i < _cols.length; i++)
              SizedBox(
                width: _cols[i].width,
                child: i == 0
                    ? const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('Action', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)))
                    : InkWell(
                        onTap: () => setState(() {
                          if (_sort == i) {
                            _descending = !_descending;
                          } else {
                            _sort = i;
                            _descending = _cols[i].numeric; // numbers: highest first
                          }
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(children: [
                            Flexible(child: Text(_cols[i].label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            Icon(
                              _sort == i ? (_descending ? Icons.arrow_downward : Icons.arrow_upward) : Icons.unfold_more,
                              size: 14,
                              color: _sort == i ? AppColors.textPrimary : AppColors.textSecondary,
                            ),
                          ]),
                        ),
                      ),
              ),
          ],
        ),
      );

  Widget _filterRow() => Container(
        color: AppColors.background,
        height: 40,
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            for (var i = 0; i < _cols.length; i++)
              SizedBox(
                width: _cols[i].width,
                child: i == 0
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _cols[i].category ? _categoryFilter(i) : TextField(
                          controller: _filters[i],
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: _cols[i].numeric ? 'e.g. <2.5' : 'Filter',
                            hintStyle: const TextStyle(fontSize: 11),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.border)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.border)),
                          ),
                        ),
                      ),
              ),
          ],
        ),
      );

  /// The values of a category column, as a dropdown.
  Widget _categoryFilter(int i) {
    final col = _cols[i];
    final current = _filters[i].text;
    // Each value once, in the column's own order (e.g. worst risk first).
    final keys = <String, Object?>{};
    for (final r in _rows) {
      keys.putIfAbsent(col.text(r), () => col.sortKey(r));
    }
    final values = keys.keys.where((v) => v != '—').toList()
      ..sort((a, b) {
        final ka = keys[a], kb = keys[b];
        return ka is num && kb is num ? kb.compareTo(ka) : a.toLowerCase().compareTo(b.toLowerCase());
      });
    final options = <String>{...col.groups.keys, ...values, if (current.isNotEmpty) current};
    return Container(
      padding: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: current.isEmpty ? Colors.white : AppColors.bgFadedLemon,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          iconSize: 18,
          value: current,
          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          menuMaxHeight: 360,
          items: [
            const DropdownMenuItem(value: '', child: Text('All', style: TextStyle(fontSize: 12))),
            for (final o in options) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
          ],
          onChanged: (v) => setState(() => _filters[i].text = v ?? ''),
        ),
      ),
    );
  }

  Widget _row(_Row r, int index) => Container(
        color: index.isOdd ? AppColors.background.withValues(alpha: 0.5) : null,
        child: Row(
          children: [
            for (var i = 0; i < _cols.length; i++)
              SizedBox(
                width: _cols[i].width,
                child: i == 0
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        child: ElevatedButton(
                          onPressed: () => showStudentProfile(context, r.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.textPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          child: const Text('Profile', style: TextStyle(fontSize: 11)),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          _cols[i].text(r),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: _cols[i].numeric ? TextAlign.right : TextAlign.left,
                          style: TextStyle(fontSize: 12, color: _cols[i].color?.call(r), fontWeight: _cols[i].color?.call(r) == null ? null : FontWeight.w600),
                        ),
                      ),
              ),
          ],
        ),
      );
}

/// "Table / Cards" switch used above student lists.
class ViewSwitch extends StatelessWidget {
  final bool table;
  final ValueChanged<bool> onChanged;
  final String otherLabel;
  const ViewSwitch({super.key, required this.table, required this.onChanged, this.otherLabel = 'Cards'});

  @override
  Widget build(BuildContext context) => SegmentedButton<bool>(
        segments: [
          const ButtonSegment(value: true, label: Text('Full table'), icon: Icon(Icons.table_chart_outlined, size: 16)),
          ButtonSegment(value: false, label: Text(otherLabel), icon: const Icon(Icons.view_agenda_outlined, size: 16)),
        ],
        selected: {table},
        onSelectionChanged: (s) => onChanged(s.first),
      );
}
