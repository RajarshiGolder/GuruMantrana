// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/inactivity.dart';
import '../../../../core/models/mentoring_score.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../shared/notification_target.dart';
import '../../shared/empty_state.dart';
import '../models/student_model.dart';
import '../widgets/student_detail_dialog.dart';
import '../../shared/student_profile_dialog.dart';
import '../widgets/assessment_marks_dialog.dart';
import '../../shared/marks_breakdown.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../../student_portal/widgets/request_counselling_dialog.dart';
import '../../../../core/models/dropout_request.dart';
import '../../../../core/services/dropout_service.dart';
import '../../shared/dropout_widgets.dart';
import '../../shared/guardian_message_dialog.dart';
import '../../shared/student_data_table.dart';
import '../../../../core/models/student_figures.dart';

/// A teacher's students, in two contexts:
/// - My Mentees: students assigned to this teacher as mentor (live data).
/// - Course Students: students in the teacher's course sections (not built yet).
class MyStudentsPage extends StatefulWidget {
  const MyStudentsPage({super.key});

  @override
  State<MyStudentsPage> createState() => _MyStudentsPageState();
}

class _MyStudentsPageState extends State<MyStudentsPage> {
  late bool _courseMode = _preset?[NotificationTarget.viewKey] == NotificationTarget.courses;

  /// Mentees as the full data table instead of cards.
  bool _menteeTable = false;

  /// Set by a tapped card here, or on the dashboard.
  ListPreset? _preset = DashboardNav.take('My Students');

  void _show(Map<String, String> filters) => setState(() => _preset = ListPreset(filters));

  /// Held once, so switching views does not resubscribe (and flash).
  final _mentees = UniversityAdminService().streamMyMentees();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_courseMode ? 'Course Students' : 'My Mentees', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    _courseMode
                        ? 'Students in the course sections you teach.'
                        : 'Students assigned to you as their mentor for the length of their studies.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              _ModeSwitch(
                courseMode: _courseMode,
                onChanged: (value) => setState(() => _courseMode = value),
              ),
            ],
          ),
          const SizedBox(height: 32),
          if (_courseMode) _buildCourseStudents() else _buildMentees(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildCourseStudents() {
    if (AppSession().userId == null) {
      return const EmptyState(
        icon: Icons.info_outline,
        message: 'Demo accounts teach no sections. Sign in with a real teacher account to see your course students.',
      );
    }
    return LiveList<CourseSection>(
      stream: _taughtSections,
      builder: (context, sections) {
        if (sections.isEmpty) {
          return const EmptyState(
            icon: Icons.menu_book_outlined,
            message: 'You are not teaching any course sections yet. Sections are set up by your coordinator or academic administrator.',
          );
        }
        return Column(
          children: [
            for (final s in sections) ...[
              _SectionStudents(section: s),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
    );
  }

  final _taughtSections = SectionService().streamTaught();

  /// The same sections, for the Grade button on mentee cards.
  late final _sectionsForMentees = AppSession().userId == null ? Stream.value(const <CourseSection>[]) : SectionService().streamTaught();

  /// This mentor's drop requests, to mark mentees already waiting for a decision.
  late final _myDropRequests = AppSession().userId == null ? Stream.value(const <DropoutRequest>[]) : DropoutService().streamMine();

  /// Opened with the page, so the mentee cards do not wait for them afterwards.
  late final _warm = [_sectionsForMentees.listen((_) {}, onError: (_) {}), _myDropRequests.listen((_) {}, onError: (_) {})];

  @override
  void initState() {
    super.initState();
    _warm;
  }

  @override
  void dispose() {
    for (final w in _warm) {
      w.cancel();
    }
    super.dispose();
  }

  Widget _buildMentees() {
    if (AppSession().userId == null) {
      return const EmptyState(
        icon: Icons.info_outline,
        message: 'Demo accounts have no assigned mentees. Sign in with a real teacher account to see your mentees.',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _mentees,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Error loading mentees: ${snapshot.error}', style: const TextStyle(color: Colors.red));
        }
        if (!snapshot.hasData) {
          return const SkeletonPage(cards: 6);
        }

        final mentees = snapshot.data!.docs
            .map((d) => StudentModel.fromFirestore(d.data() as Map<String, dynamic>, d.id))
            .toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
        final active = mentees.where((s) => s.academicStatus == 'Active').length;
        final serious = mentees.where((s) => s.attentionLevel == AttentionLevel.serious).length;
        final high = mentees.where((s) => s.attentionLevel == AttentionLevel.high).length;
        final moderate = mentees.where((s) => s.attentionLevel == AttentionLevel.moderate).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth >= 1024 ? 6 : (constraints.maxWidth >= 600 ? 2 : 1);
                return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    SummaryStatCard(title: 'Total Mentees', value: '${mentees.length}', icon: Icons.school_outlined, onTap: () => _show({})),
                    SummaryStatCard(title: 'Active', value: '$active', icon: Icons.check_circle_outline, onTap: () => _show({PresetKey.status: 'Active'})),
                    SummaryStatCard(title: 'Serious Risk', value: '$serious', icon: Icons.priority_high_rounded, tone: StatTone.risk, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.serious)})),
                    SummaryStatCard(title: 'High Risk', value: '$high', icon: Icons.trending_down_rounded, tone: StatTone.high, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.high)})),
                    SummaryStatCard(title: 'Moderate Risk', value: '$moderate', icon: Icons.warning_amber_rounded, tone: StatTone.warning, onTap: () => _show({PresetKey.risk: PresetKey.level(AttentionLevel.moderate)})),
                    SummaryStatCard(title: 'Inactive 2+ Months', value: '${mentees.where((s) => Inactivity.isInactive(s.activity)).length}', icon: Icons.person_off_outlined, tone: StatTone.warning, onTap: () => _show({PresetKey.activity: Inactivity.anyInactive})),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            if (mentees.isNotEmpty) ...[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  headerButton('Message guardians', Icons.campaign_outlined, () => showGuardianMessageDialog(context, {
                        for (final d in snapshot.data!.docs) d.id: d.data() as Map<String, dynamic>,
                      })),
                  const Text('Email or SMS the guardians of mentees who are falling behind.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ViewSwitch(table: _menteeTable, onChanged: (v) => setState(() => _menteeTable = v)),
                ],
              ),
              const SizedBox(height: 24),
            ],
            if (mentees.isNotEmpty && _menteeTable)
              StudentDataTable(
                exportName: 'my-mentees',
                preset: _preset,
                students: [for (final d in snapshot.data!.docs) MapEntry(d.id, d.data() as Map<String, dynamic>)],
              )
            else if (mentees.isEmpty)
              const EmptyState(
                icon: Icons.school_outlined,
                message: 'No students are assigned to you yet. Your department coordinator assigns mentees.',
              )
            else
              FilterableList<StudentModel>(
                preset: _preset,
                items: mentees,
                searchHint: 'Search by student name or ID',
                searchText: (s) => '${s.fullName} ${s.studentId} ${s.email ?? ''}',
                filters: [
                  ListFilter(PresetKey.risk, (s) => AttentionLevel.label(s.attentionLevel), groups: FilterGroups.risk),
                  ListFilter(PresetKey.activity, (s) => s.activity, groups: const {Inactivity.anyInactive: Inactivity.isInactive}),
                  ListFilter('Status', (s) => s.academicStatus),
                  ListFilter('Program', (s) => s.program),
                  ListFilter('Semester', (s) => s.semester),
                ],
                sorts: [
                  ListSort('Name', (s) => s.fullName),
                  ListSort('Student ID', (s) => s.studentId),
                  ListSort('Attention (worst first)', (s) => AttentionLevel.rank(s.attentionLevel), descending: true),
                  ListSort('Semester', (s) => s.semester),
                  ListSort('Mentoring score (lowest first)', (s) => s.mentoringScore),
                  ListSort('CGPA (lowest first)', (s) => s.cgpa),
                  ListSort('Batch', (s) => s.batch),
                  ListSort('Program', (s) => s.program),
                ],
                builder: (context, filtered) => StreamBuilder<List<DropoutRequest>>(
                  stream: _myDropRequests,
                  builder: (context, drops) => StreamBuilder<List<CourseSection>>(
                  stream: _sectionsForMentees,
                  builder: (context, taught) => LayoutBuilder(
                    builder: (context, constraints) {
                      if ((!drops.hasData && !drops.hasError) || (!taught.hasData && !taught.hasError)) return const SkeletonList();
                      final sections = taught.data ?? const <CourseSection>[];
                      final dropPending = {
                        for (final r in drops.data ?? const <DropoutRequest>[]) if (r.isPending) r.studentDocId,
                      };
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth >= 1024 ? 2 : 1,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 118,
                        ),
                        itemBuilder: (context, index) {
                          final st = filtered[index];
                          return _MenteeCard(
                            student: st,
                            gradable: [for (final s in sections) if (s.studentDocIds.contains(st.docId)) s],
                            dropPending: dropPending.contains(st.docId),
                          );
                        },
                      );
                    },
                  ),
                ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  final bool courseMode;
  final ValueChanged<bool> onChanged;

  const _ModeSwitch({required this.courseMode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, IconData icon, bool selected, bool value) {
      return ChoiceChip(
        label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(label)]),
        selected: selected,
        onSelected: (on) {
          if (on) onChanged(value);
        },
        selectedColor: AppColors.accent,
        backgroundColor: Colors.transparent,
        labelStyle: TextStyle(color: AppColors.textPrimary, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip('My Mentees', Icons.shield_outlined, !courseMode, false),
          const SizedBox(width: 4),
          chip('Course Students', Icons.menu_book_outlined, courseMode, true),
        ],
      ),
    );
  }
}

class _MenteeCard extends StatelessWidget {
  final StudentModel student;

  /// Sections this teacher teaches that the mentee is enrolled in.
  final List<CourseSection> gradable;

  /// A drop request for this mentee is waiting for the Department Head.
  final bool dropPending;

  const _MenteeCard({required this.student, this.gradable = const [], this.dropPending = false});

  /// Opens marks entry for this mentee, asking which course first when the
  /// teacher teaches them in more than one section.
  Future<void> _grade(BuildContext context) async {
    final row = {'_docId': student.docId, 'fullName': student.fullName, 'studentId': student.studentId};
    final section = gradable.length == 1
        ? gradable.first
        : await showDialog<CourseSection>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: Text('Grade ${student.fullName} in…'),
              children: [
                for (final s in gradable)
                  SimpleDialogOption(onPressed: () => Navigator.pop(ctx, s), child: Text(s.title)),
              ],
            ),
          );
    if (section == null || !context.mounted) return;
    await showMarksEntry(context, section, [row]);
  }

  Color get _statusColor {
    switch (student.academicStatus) {
      case 'Active':
        return AppColors.textSecondary;
      case 'Requires Attention':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = [
      if (student.program != '—') student.program,
      if (student.semester != '—') student.semester,
      if (Inactivity.isWatched(student.activity)) '${student.inactiveDays} days inactive',
    ].join(' • ');

    // Only students at risk (or marked "Requires Attention") are colored.
    final level = student.attentionLevel != AttentionLevel.none
        ? student.attentionLevel
        : (student.academicStatus == 'Requires Attention' ? AttentionLevel.serious : AttentionLevel.none);
    final atRisk = level != AttentionLevel.none;
    final tint = atRisk ? AttentionLevel.color(level) : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: atRisk ? AttentionLevel.background(level) : AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: atRisk ? tint.withValues(alpha: 0.45) : AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: atRisk ? tint.withValues(alpha: 0.18) : AppColors.background,
                child: Text(student.fullName[0].toUpperCase(), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: atRisk ? tint : AppColors.textPrimary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis),
                    Text(
                      'ID: ${student.studentId}${student.cgpa == null ? '' : ' • CGPA ${StudentFigures.format(student.cgpa)}'} • Score ${MentoringScore.format(student.mentoringScore)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (student.attentionLevel != AttentionLevel.none)
                Tooltip(
                  message: student.attentionReason ?? '',
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AttentionLevel.background(student.attentionLevel),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      AttentionLevel.label(student.attentionLevel),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AttentionLevel.color(student.attentionLevel)),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(student.academicStatus, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _statusColor)),
                ),
            ],
          ),
          const Spacer(),
          LayoutBuilder(builder: (context, box) {
            // Serious-zone mentees: the mentor may ask the Department Head to drop them.
            final canAskDrop = student.docId != null && !dropPending && student.attentionLevel == AttentionLevel.serious;
            // Two months or more without any activity.
            final canAskInactive = student.docId != null && !dropPending && (student.inactiveDays ?? 0) >= Inactivity.dropDays;
            void askInactive() => showDropRequestDialog(context, studentDocId: student.docId!, studentName: student.fullName, kind: DropoutKind.inactive);
            final hasCourses = student.docId != null;
            // Only when this teacher also teaches the mentee in a section.
            final canGrade = gradable.isNotEmpty;
            // Narrow cards (phones): the extra actions go into a "⋯" menu so
            // the row always fits; "View Profile" stays a button.
            final narrow = box.maxWidth < 460;
            return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  details.isEmpty ? 'Program not recorded' : details,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (student.docId != null && dropPending) ...[
                Tooltip(
                  message: 'Waiting for the Department Head',
                  child: Text(narrow ? 'Drop asked' : 'Drop requested', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.orange)),
                ),
                const SizedBox(width: 8),
              ],
              if (narrow && (canAskDrop || canAskInactive || hasCourses || canGrade))
                PopupMenuButton<String>(
                  tooltip: 'More actions',
                  icon: const Icon(Icons.more_horiz, color: AppColors.textSecondary),
                  onSelected: (v) {
                    if (v == 'drop') showDropRequestDialog(context, studentDocId: student.docId!, studentName: student.fullName);
                    if (v == 'inactive') askInactive();
                    if (v == 'courses') showDialog(context: context, builder: (_) => _MenteeCoursesDialog(student: student));
                    if (v == 'grade') _grade(context);
                  },
                  itemBuilder: (_) => [
                    if (canGrade) const PopupMenuItem(value: 'grade', child: Text('Grade')),
                    if (hasCourses) const PopupMenuItem(value: 'courses', child: Text('Courses')),
                    if (canAskDrop) const PopupMenuItem(value: 'drop', child: Text('Ask to drop', style: TextStyle(color: Colors.redAccent))),
                    if (canAskInactive) const PopupMenuItem(value: 'inactive', child: Text('Drop: inactive', style: TextStyle(color: Colors.redAccent))),
                  ],
                ),
              if (!narrow) ...[
                if (canAskDrop) ...[
                  cardAction('Ask to drop', () => showDropRequestDialog(context, studentDocId: student.docId!, studentName: student.fullName), danger: true),
                  const SizedBox(width: 8),
                ],
                if (canAskInactive) ...[
                  cardAction('Drop: inactive', askInactive, danger: true),
                  const SizedBox(width: 8),
                ],
                if (hasCourses) ...[
                  cardAction('Courses', () => showDialog(context: context, builder: (_) => _MenteeCoursesDialog(student: student))),
                  const SizedBox(width: 8),
                ],
                if (canGrade) ...[
                  cardAction('Grade', () => _grade(context), primary: true),
                  const SizedBox(width: 8),
                ],
              ],
              ElevatedButton(
                onPressed: () => student.docId == null
                    ? showDialog(context: context, builder: (_) => StudentDetailDialog(student: student))
                    : showStudentProfile(context, student.docId!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.textPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: const Text('View Profile', style: TextStyle(fontSize: 12)),
              ),
            ],
          );
          }),
        ],
      ),
    );
  }
}

/// One section the teacher teaches, with its enrolled students. Each student
/// can be flagged to their mentor (a counselling request) or opened.
class _SectionStudents extends StatefulWidget {
  final CourseSection section;

  const _SectionStudents({required this.section});

  @override
  State<_SectionStudents> createState() => _SectionStudentsState();
}

class _SectionStudentsState extends State<_SectionStudents> {
  late Future<List<Map<String, dynamic>>> _students = SectionService().studentsOf(widget.section);
  bool _table = false;

  @override
  void didUpdateWidget(covariant _SectionStudents old) {
    super.didUpdateWidget(old);
    if (old.section.studentDocIds.join() != widget.section.studentDocIds.join()) {
      _students = SectionService().studentsOf(widget.section);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            '${s.studentDocIds.length} student(s)${s.session.isEmpty ? '' : ' • ${s.session}'}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _students,
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text('Could not load students: ${snapshot.error}', style: const TextStyle(color: Colors.red));
              if (!snapshot.hasData) return const SkeletonLines();
              final students = snapshot.data!;
              if (students.isEmpty) {
                return const Text('No students enrolled yet.', style: TextStyle(color: AppColors.textSecondary));
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: cardAction(
                      s.grades.isEmpty && s.assessmentMarks.isEmpty ? 'Enter Marks' : 'Edit Marks (${s.grades.length}/${students.length} graded)',
                      () => showMarksEntry(context, s, students),
                      primary: true,
                    ),
                  ),
                  ViewSwitch(table: _table, onChanged: (v) => setState(() => _table = v), otherLabel: 'List'),
                  const SizedBox(height: 12),
                  if (_table)
                    // Course teachers get the academic view (no fees or
                    // family contacts) plus each student's grade here.
                    StudentDataTable(
                      finance: false,
                      height: 420,
                      exportName: 'section-${s.courseCode}-${s.sectionName}'.replaceAll(RegExp(r'[^A-Za-z0-9-]'), ''),
                      extra: [('Grade', (id) => s.grades[id]?.summary ?? 'Not graded')],
                      students: [for (final st in students) MapEntry(st['_docId'] as String, st)],
                    )
                  else
                  FilterableList<Map<String, dynamic>>(
                    items: students,
                    searchHint: 'Search student name or ID',
                    searchText: (st) => '${st['fullName']} ${st['studentId']} ${st['assignedMentorName'] ?? ''}',
                    filters: [
                      ListFilter('Grade', (st) => s.grades[st['_docId']]?.letter ?? 'Not graded'),
                      ListFilter('Attention', (st) => AttentionLevel.label(effectiveAttentionLevel(st))),
                      ListFilter('Mentor', (st) => '${st['assignedMentorName'] ?? 'Not assigned'}'),
                    ],
                    sorts: [
                      ListSort('Name', (st) => st['fullName'] as String?),
                      ListSort('Student ID', (st) => st['studentId'] as String?),
                      ListSort('Marks (highest first)', (st) => s.grades[st['_docId']]?.marks, descending: true),
                      ListSort('Attention (worst first)', (st) => AttentionLevel.rank(effectiveAttentionLevel(st)), descending: true),
                      ListSort('Mentoring score (lowest first)', (st) => MentoringScore.of(st)),
                      ListSort('CGPA (lowest first)', (st) => StudentFigures.cgpa(st)),
                      ListSort('Mentor', (st) => st['assignedMentorName'] as String?),
                    ],
                    builder: (context, shown) => Column(
                      children: [
                  for (final st in shown)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.accent,
                            child: Text('${st['fullName'] ?? '?'}'[0].toUpperCase(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${st['fullName']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                Text(
                                  'ID: ${st['studentId'] ?? '-'} • Score ${MentoringScore.format(MentoringScore.of(st))} • Mentor: ${st['assignedMentorName'] ?? 'not assigned'}'
                                  ' • ${s.grades[st['_docId']]?.summary ?? 'not graded'}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          // Shown for everyone: a student without a mentor is
                          // flagged to the department coordinator instead.
                          cardAction(
                              'Flag to Mentor',
                              () => showDialog(
                                context: context,
                                builder: (_) => RequestCounsellingDialog(studentDocId: st['_docId'] as String, studentName: '${st['fullName']}'),
                              ),
                            ),
                          const SizedBox(width: 8),
                          cardAction('Grade', () => showMarksEntry(context, s, [st]), primary: true),
                          const SizedBox(width: 8),
                          cardAction('Profile', () => showStudentProfile(context, st['_docId'] as String)),
                        ],
                      ),
                    ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A mentee's course sections and grades, for their mentor.
class _MenteeCoursesDialog extends StatelessWidget {
  final StudentModel student;
  const _MenteeCoursesDialog({required this.student});

  @override
  Widget build(BuildContext context) {
    final docId = student.docId!;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('${student.fullName}: Courses', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: SizedBox(
        width: 520,
        child: LiveList<CourseSection>(
          stream: SectionService().streamForStudent(docId),
          builder: (context, sections) {
            if (sections.isEmpty) {
              return const Text('Not enrolled in any course sections.', style: TextStyle(color: AppColors.textSecondary));
            }
            final graded = sections.map((s) => s.grades[docId]).whereType<StudentGrade>().toList();
            final average = graded.isEmpty ? null : graded.map((g) => g.point).reduce((a, b) => a + b) / graded.length;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  average == null
                      ? 'No grades entered yet.'
                      : 'Average grade point this term: ${average.toStringAsFixed(2)} (${graded.length} of ${sections.length} courses graded)',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                for (final s in sections)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              Text('Teacher: ${s.teacherName}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Text(
                          s.grades[docId]?.summary ?? 'Not graded',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: (s.grades[docId]?.letter == 'F') ? Colors.red : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        cardAction('Marks', () => showMarksBreakdown(context, s, docId)),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    );
  }
}
