// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/auth/rbac_models.dart';
import '../../../../core/auth/rbac_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/mentoring_score.dart';
import '../../../../core/models/mentoring_models.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/mentoring_service.dart';
import '../../../../core/services/section_service.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/utils/csv.dart';
import '../../../../core/utils/file_download.dart';
import '../../shared/mentoring_widgets.dart';

/// One table of a report: what it shows, its columns and rows.
class ReportTable {
  final String key;
  final String title;
  final String description;
  final List<String> columns;
  final List<List<Object?>> rows;

  /// Columns that hold numbers (right-aligned).
  final Set<int> numeric;

  const ReportTable({
    required this.key,
    required this.title,
    required this.description,
    required this.columns,
    required this.rows,
    this.numeric = const {},
  });
}

/// Builds the report tables from live records. Kept apart from the page so
/// it can be tested without Firestore.
class ReportBuilder {
  final List<Map<String, dynamic>> students; // each with '_docId'
  final List<Map<String, dynamic>> teachers; // each with '_docId'
  final List<CourseSection> sections;
  final List<CounsellingRequest> requests;

  /// Server-side counts per department name. When given, "Students by
  /// department" uses them instead of [students] (which may then hold only
  /// the at-risk students).
  final Map<String, StudentCounts>? departmentCounts;

  /// Mentees per teacher (doc id), counted on the server.
  final Map<String, int>? menteeTotals;

  /// Students for "Mentoring scores" (e.g. the lowest 200), when they are
  /// not the same as [students].
  final List<Map<String, dynamic>>? scoreStudents;

  ReportBuilder({
    required this.students,
    required this.teachers,
    required this.sections,
    required this.requests,
    this.departmentCounts,
    this.menteeTotals,
    this.scoreStudents,
  });

  static String _dept(Map<String, dynamic> m) {
    final d = '${m['department'] ?? ''}'.trim();
    return d.isEmpty ? 'No department' : d;
  }

  static String _avg(List<double> v) => v.isEmpty ? '-' : (v.reduce((a, b) => a + b) / v.length).toStringAsFixed(1);

  List<ReportTable> build() => [byDepartment(), mentorLoad(), gradesPerCourse(), attentionList(), mentoringScores(), counsellingSummary()];

  ReportTable byDepartment() {
    final counted = departmentCounts;
    if (counted != null) {
      List<Object?> row(String name, StudentCounts c) =>
          [name, c.total, c.byStatus['Active'] ?? 0, c.assigned, c.unassigned, c.moderate, c.high, c.serious];
      final names = counted.keys.toList()..sort();
      int sum(int Function(StudentCounts c) f) => counted.values.fold(0, (a, c) => a + f(c));
      return ReportTable(
        key: 'students-by-department',
        title: 'Students by department',
        description: 'Head count per department, with mentor coverage and students needing attention (counted on the server).',
        columns: const ['Department', 'Students', 'Active', 'With mentor', 'Without mentor', 'Moderate risk', 'High risk', 'Serious risk'],
        numeric: const {1, 2, 3, 4, 5, 6, 7},
        rows: [
          for (final n in names) row(n, counted[n]!),
          if (names.length > 1)
            ['Total', sum((c) => c.total), sum((c) => c.byStatus['Active'] ?? 0), sum((c) => c.assigned), sum((c) => c.unassigned),
             sum((c) => c.moderate), sum((c) => c.high), sum((c) => c.serious)],
        ],
      );
    }
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final s in students) {
      groups.putIfAbsent(_dept(s), () => []).add(s);
    }
    List<Object?> row(String name, List<Map<String, dynamic>> list) {
      int count(bool Function(Map<String, dynamic>) test) => list.where(test).length;
      return [
        name,
        list.length,
        count((s) => (s['studentStatus'] ?? 'Active') == 'Active'),
        count((s) => '${s['assignedMentorId'] ?? ''}'.isNotEmpty),
        count((s) => '${s['assignedMentorId'] ?? ''}'.isEmpty),
        count((s) => effectiveAttentionLevel(s) == AttentionLevel.moderate),
        count((s) => effectiveAttentionLevel(s) == AttentionLevel.high),
        count((s) => effectiveAttentionLevel(s) == AttentionLevel.serious),
      ];
    }

    final names = groups.keys.toList()..sort();
    return ReportTable(
      key: 'students-by-department',
      title: 'Students by department',
      description: 'Head count per department, with mentor coverage and students needing attention.',
      columns: const ['Department', 'Students', 'Active', 'With mentor', 'Without mentor', 'Moderate risk', 'High risk', 'Serious risk'],
      numeric: const {1, 2, 3, 4, 5, 6, 7},
      rows: [
        for (final n in names) row(n, groups[n]!),
        if (names.length > 1) row('Total', students),
      ],
    );
  }

  ReportTable mentorLoad() {
    final open = {CounsellingStatus.pending, CounsellingStatus.accepted};
    final rows = [
      for (final t in teachers)
        () {
          final mentees = students.where((s) => s['assignedMentorId'] == t['_docId']).toList();
          return <Object?>[
            '${t['fullName'] ?? 'Unknown'}',
            _dept(t),
            menteeTotals?[t['_docId']] ?? mentees.length,
            mentees.where((s) => effectiveAttentionLevel(s) == AttentionLevel.moderate || effectiveAttentionLevel(s) == AttentionLevel.high).length,
            mentees.where((s) => effectiveAttentionLevel(s) == AttentionLevel.serious).length,
            requests.where((r) => r.mentorId == t['_docId'] && open.contains(r.status)).length,
            sections.where((s) => s.teacherId == t['_docId']).length,
          ];
        }(),
    ]..sort((a, b) => (b[2] as int).compareTo(a[2] as int));
    return ReportTable(
      key: 'mentor-load',
      title: 'Mentor load',
      description: 'Mentees per teacher, how many need attention, open counselling requests and sections taught.',
      columns: const ['Teacher', 'Department', 'Mentees', 'Moderate / high risk', 'Serious risk', 'Open counselling', 'Sections taught'],
      numeric: const {2, 3, 4, 5, 6},
      rows: rows,
    );
  }

  ReportTable gradesPerCourse() {
    final rows = [
      for (final s in sections)
        () {
          final grades = [for (final id in s.studentDocIds) if (s.grades[id] != null) s.grades[id]!];
          final marks = [for (final g in grades) g.marks];
          return <Object?>[
            s.courseCode,
            s.courseName,
            s.sectionName,
            s.session,
            s.teacherName,
            s.studentDocIds.length,
            grades.length,
            _avg(marks),
            marks.isEmpty ? '-' : marks.reduce((a, b) => a > b ? a : b).toStringAsFixed(1),
            marks.isEmpty ? '-' : marks.reduce((a, b) => a < b ? a : b).toStringAsFixed(1),
            grades.where((g) => g.letter != 'F').length,
            grades.where((g) => g.letter == 'F').length,
          ];
        }(),
    ];
    return ReportTable(
      key: 'grades-per-course',
      title: 'Grades per course',
      description: 'Each course section: students enrolled and graded, average / highest / lowest total marks, passes and fails.',
      columns: const ['Code', 'Course', 'Section', 'Session', 'Teacher', 'Enrolled', 'Graded', 'Average', 'Highest', 'Lowest', 'Passed', 'Failed (F)'],
      numeric: const {5, 6, 7, 8, 9, 10, 11},
      rows: rows,
    );
  }

  ReportTable attentionList() {
    final flagged = students.where((s) => effectiveAttentionLevel(s) != AttentionLevel.none).toList()
      ..sort((a, b) {
        final byLevel = AttentionLevel.rank(effectiveAttentionLevel(b)).compareTo(AttentionLevel.rank(effectiveAttentionLevel(a)));
        return byLevel != 0 ? byLevel : '${a['fullName']}'.compareTo('${b['fullName']}');
      });
    return ReportTable(
      key: 'attention-list',
      title: 'Attention list',
      description: 'Students in a moderate, high or serious risk zone (set by each department) in any assessment, or marked "Requires Attention" by staff.',
      columns: const ['Student', 'Student ID', 'Department', 'Mentor', 'Level', 'Reasons'],
      rows: [
        for (final s in flagged)
          [
            '${s['fullName'] ?? ''}',
            '${s['studentId'] ?? ''}',
            _dept(s),
            '${s['assignedMentorName'] ?? 'Not assigned'}',
            AttentionLevel.label(effectiveAttentionLevel(s)),
            [
              ...StudentAttention.fromMap(s['attention']).reasons.map((r) => r.text),
              if (s['studentStatus'] == 'Requires Attention') 'Marked "Requires Attention" by staff',
            ].join('; '),
          ],
      ],
    );
  }

  ReportTable mentoringScores() {
    final limited = scoreStudents != null;
    final sorted = [...(scoreStudents ?? students)]..sort((a, b) => MentoringScore.of(a).compareTo(MentoringScore.of(b)));
    return ReportTable(
      key: 'mentoring-scores',
      title: 'Mentoring scores',
      description: limited
          ? 'Students with a recorded mentoring score, lowest first (up to 200). Every student starts at 100; anyone not listed is still at 100. '
              'Open a student\'s profile to see why a score changed.'
          : 'Every student\'s mentoring score (started at 100), lowest first. Open a student\'s profile to see why it changed.',
      columns: const ['Student', 'Student ID', 'Department', 'Mentor', 'Score', 'Band', 'Risk level'],
      numeric: const {4},
      rows: [
        for (final s in sorted)
          [
            '${s['fullName'] ?? ''}',
            '${s['studentId'] ?? ''}',
            _dept(s),
            '${s['assignedMentorName'] ?? 'Not assigned'}',
            MentoringScore.format(MentoringScore.of(s)),
            MentoringScore.band(MentoringScore.of(s)),
            AttentionLevel.label(effectiveAttentionLevel(s)),
          ],
      ],
    );
  }

  ReportTable counsellingSummary() {
    final groups = <String, List<CounsellingRequest>>{};
    for (final r in requests) {
      groups.putIfAbsent(r.mentorName.isEmpty ? 'No mentor' : r.mentorName, () => []).add(r);
    }
    List<Object?> row(String name, List<CounsellingRequest> list) {
      int count(String status) => list.where((r) => r.status == status).length;
      return [
        name,
        list.length,
        count(CounsellingStatus.pending),
        count(CounsellingStatus.accepted),
        count(CounsellingStatus.completed),
        count(CounsellingStatus.declined),
      ];
    }

    final names = groups.keys.toList()..sort();
    return ReportTable(
      key: 'counselling-summary',
      title: 'Counselling summary',
      description: 'Counselling requests per mentor, by status.',
      columns: const ['Mentor', 'Requests', 'Pending', 'Accepted', 'Completed', 'Declined'],
      numeric: const {1, 2, 3, 4, 5},
      rows: [
        for (final n in names) row(n, groups[n]!),
        if (names.length > 1) row('Total', requests),
      ],
    );
  }
}

/// The student data a report needs, loaded without reading every student.
class _StudentData {
  final List<Map<String, dynamic>> atRisk;
  final List<Map<String, dynamic>> lowestScores;
  final Map<String, StudentCounts> departmentCounts;
  const _StudentData(this.atRisk, this.lowestScores, this.departmentCounts);
}

/// Live reports for admins and coordinators (limited to the coordinator's
/// department), each downloadable as a CSV file.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  /// How many of the lowest mentoring scores the report lists.
  static const scoreRows = 200;

  /// Instead of every student: the at-risk students, the lowest scores and
  /// per-department counts (all worked out or filtered on the server).
  late final Future<_StudentData> _studentData = () async {
    final s = UniversityAdminService();
    final results = await Future.wait([s.atRiskStudents(), s.lowestScoreStudents(scoreRows), s.departmentCounts()]);
    List<Map<String, dynamic>> maps(Object? list) =>
        [for (final d in list as List<QueryDocumentSnapshot<Map<String, dynamic>>>) {...d.data(), '_docId': d.id}];
    return _StudentData(maps(results[0]), maps(results[1]), results[2] as Map<String, StudentCounts>);
  }();
  final _teachers = UniversityAdminService().streamMentors();
  final _sections = SectionService().streamManaged();
  final _requests = MentoringService().streamRequests();
  int _selected = 0;

  static List<Map<String, dynamic>> _maps(QuerySnapshot? s) =>
      [for (final d in s?.docs ?? const <QueryDocumentSnapshot>[]) {...(d.data() as Map<String, dynamic>), '_docId': d.id}];

  Future<void> _download(ReportTable t) async {
    final date = DateTime.now().toIso8601String().substring(0, 10);
    try {
      downloadTextFile('guru-mantrana-${t.key}-$date.csv', toCsv(t.columns, t.rows));
      await AuditService().log(
        module: AuditModule.reports,
        action: 'Exported report',
        target: t.title,
        details: '${t.rows.length} rows (CSV)',
        departmentId: UniversityAdminService().scopeDepartmentId,
      );
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scoped = UniversityAdminService().scopeDepartmentId != null;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MentoringHeader(
            title: 'Reports',
            description: scoped
                ? 'Live reports for ${AppSession().departmentName ?? 'your department'}. Download any table as a CSV file.'
                : 'Live reports for the whole university. Download any table as a CSV file.',
          ),
          FutureBuilder<_StudentData>(
            future: _studentData,
            builder: (context, students) => StreamBuilder<QuerySnapshot>(
              stream: _teachers,
              builder: (context, teachers) => StreamBuilder<List<CourseSection>>(
                stream: _sections,
                builder: (context, sections) => StreamBuilder<List<CounsellingRequest>>(
                  stream: _requests,
                  builder: (context, requests) {
                    final all = [students, teachers, sections, requests];
                    final error = all.where((s) => s.hasError).map((s) => s.error).firstOrNull;
                    if (error != null) {
                      return Text('Could not load the reports: ${errorText(error)}', style: const TextStyle(color: Colors.red));
                    }
                    if (all.any((s) => !s.hasData)) {
                      return const SkeletonTable();
                    }
                    final teacherMaps = _maps(teachers.data);
                    // Mentee totals are counted on the server per teacher.
                    return FutureBuilder<Map<String, int>>(
                      future: UniversityAdminService().menteeCounts([for (final t in teacherMaps) t['_docId'] as String]),
                      builder: (context, mentees) {
                        if (!mentees.hasData) {
                          return const SkeletonTable();
                        }
                        final data = students.data!;
                        final tables = ReportBuilder(
                          students: data.atRisk,
                          teachers: teacherMaps,
                          sections: sections.data!,
                          requests: requests.data!,
                          departmentCounts: data.departmentCounts,
                          menteeTotals: mentees.data,
                          scoreStudents: data.lowestScores,
                        ).build();
                        return _body(tables);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _body(List<ReportTable> tables) {
    final t = tables[_selected.clamp(0, tables.length - 1)];
    final canExport = RbacService().can('reports', 'export');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < tables.length; i++)
              ChoiceChip(
                label: Text('${tables[i].title} (${tables[i].rows.length})'),
                selected: i == _selected,
                onSelected: (_) => setState(() => _selected = i),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.containerBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(t.description, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  if (canExport)
                    ElevatedButton.icon(
                      onPressed: t.rows.isEmpty ? null : () => _download(t),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('Download CSV', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (t.rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('Nothing to report yet.', style: TextStyle(color: AppColors.textSecondary)),
                )
              else
                _SortableReportTable(key: ValueKey(t.key), table: t),
            ],
          ),
        ),
      ],
    );
  }
}

/// A report table with a search box; click a column title to sort by it.
/// A "Total" row stays at the bottom.
class _SortableReportTable extends StatefulWidget {
  final ReportTable table;
  const _SortableReportTable({super.key, required this.table});

  @override
  State<_SortableReportTable> createState() => _SortableReportTableState();
}

class _SortableReportTableState extends State<_SortableReportTable> {
  final _search = TextEditingController();
  int? _sort;
  bool _ascending = true;

  /// Column -> chosen value, for columns with a small set of values.
  final Map<int, String> _picked = {};

  static bool _isTotal(List<Object?> r) => r.isNotEmpty && r.first == 'Total';

  /// The different values of each category column: text, at most 25 of
  /// them, and repeated (so names and IDs are not offered).
  late final Map<int, List<String>> _categories = () {
    final t = widget.table;
    final body = t.rows.where((r) => !_isTotal(r)).toList();
    final out = <int, List<String>>{};
    for (var i = 0; i < t.columns.length; i++) {
      if (t.numeric.contains(i)) continue;
      final values = [for (final r in body) if (i < r.length) '${r[i] ?? ''}'.trim()].where((v) => v.isNotEmpty).toList();
      final distinct = values.toSet();
      if (distinct.length < 2 || distinct.length > 25 || distinct.length > values.length * 0.8) continue;
      out[i] = distinct.toList()..sort();
    }
    return out;
  }();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static Object _key(Object? v) {
    if (v is num) return v;
    final s = '${v ?? ''}'.trim();
    return num.tryParse(s.replaceAll(',', '').replaceAll('%', '')) ?? s.toLowerCase();
  }

  List<List<Object?>> get _rows {
    final t = widget.table;
    final q = _search.text.trim().toLowerCase();
    final total = t.rows.where((r) => r.isNotEmpty && r.first == 'Total').toList();
    final body = t.rows.where((r) => !(r.isNotEmpty && r.first == 'Total')).where((r) => q.isEmpty || r.any((v) => '${v ?? ''}'.toLowerCase().contains(q)))
        .where((r) => _picked.entries.every((e) => e.key < r.length && '${r[e.key] ?? ''}'.trim() == e.value))
        .toList();
    if (_sort != null) {
      final i = _sort!;
      body.sort((a, b) {
        final ka = _key(i < a.length ? a[i] : null), kb = _key(i < b.length ? b[i] : null);
        final c = ka is num && kb is num ? ka.compareTo(kb) : '$ka'.compareTo('$kb');
        return _ascending ? c : -c;
      });
    }
    return [...body, if (q.isEmpty && _picked.isEmpty) ...total];
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.table;
    final rows = _rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 260,
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search this table',
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          for (final c in _categories.entries)
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                key: ValueKey('${c.key}|${_picked[c.key]}'),
                isExpanded: true,
                initialValue: _picked[c.key] ?? '',
                decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: [
                  DropdownMenuItem(value: '', child: Text('All: ${t.columns[c.key]}', overflow: TextOverflow.ellipsis)),
                  for (final v in c.value) DropdownMenuItem(value: v, child: Text(v, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => v == null || v.isEmpty ? _picked.remove(c.key) : _picked[c.key] = v),
              ),
            ),
          if (_picked.isNotEmpty) TextButton(onPressed: () => setState(_picked.clear), child: const Text('Clear')),
          const Text('Click a column title to sort.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.background),
                columnSpacing: 24,
                dataRowMaxHeight: double.infinity,
                sortColumnIndex: _sort,
                sortAscending: _ascending,
                columns: [
                  for (var i = 0; i < t.columns.length; i++)
                    DataColumn(
                      numeric: t.numeric.contains(i),
                      onSort: (col, asc) => setState(() {
                        _sort = col;
                        _ascending = asc;
                      }),
                      label: Text(t.columns[i], style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                ],
                rows: [
                  for (final r in rows)
                    DataRow(
                      cells: [
                        for (final v in r)
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  '${v ?? ''}',
                                  style: TextStyle(fontSize: 13, fontWeight: r.first == 'Total' ? FontWeight.w700 : FontWeight.w400),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
