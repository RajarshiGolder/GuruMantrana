// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/filterable_list.dart';
import '../../../../core/models/attention.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../../../core/session/app_session.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../models/student_model.dart';
import '../widgets/student_detail_dialog.dart';
import '../widgets/assessment_marks_dialog.dart';
import '../../shared/marks_breakdown.dart';
import '../../../../core/models/section_models.dart';
import '../../../../core/services/section_service.dart';
import '../../shared/mentoring_widgets.dart';
import '../../../student_portal/widgets/request_counselling_dialog.dart';

/// A teacher's students, in two contexts:
/// - My Mentees: students assigned to this teacher as mentor (live data).
/// - Course Students: students in the teacher's course sections (not built yet).
class MyStudentsPage extends StatefulWidget {
  const MyStudentsPage({super.key});

  @override
  State<MyStudentsPage> createState() => _MyStudentsPageState();
}

class _MyStudentsPageState extends State<MyStudentsPage> {
  bool _courseMode = false;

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

  Widget _buildMentees() {
    if (AppSession().userId == null) {
      return const EmptyState(
        icon: Icons.info_outline,
        message: 'Demo accounts have no assigned mentees. Sign in with a real teacher account to see your mentees.',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: UniversityAdminService().streamMyMentees(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Error loading mentees: ${snapshot.error}', style: const TextStyle(color: Colors.red));
        }
        if (!snapshot.hasData) {
          return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
        }

        final mentees = snapshot.data!.docs
            .map((d) => StudentModel.fromFirestore(d.data() as Map<String, dynamic>, d.id))
            .toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
        final active = mentees.where((s) => s.academicStatus == 'Active').length;
        final serious = mentees.where((s) => s.attentionLevel == AttentionLevel.serious).length;
        final warning = mentees.where((s) => s.attentionLevel == AttentionLevel.warning).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                return GridView.count(
                  crossAxisCount: count,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.8,
                  children: [
                    SummaryStatCard(title: 'Total Mentees', value: '${mentees.length}', icon: Icons.school_outlined),
                    SummaryStatCard(title: 'Active', value: '$active', icon: Icons.check_circle_outline),
                    SummaryStatCard(title: 'Serious Attention (<40%)', value: '$serious', icon: Icons.priority_high_rounded),
                    SummaryStatCard(title: 'Warning Zone (<60%)', value: '$warning', icon: Icons.warning_amber_rounded),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            if (mentees.isEmpty)
              const EmptyState(
                icon: Icons.school_outlined,
                message: 'No students are assigned to you yet. Your department coordinator assigns mentees.',
              )
            else
              FilterableList<StudentModel>(
                items: mentees,
                searchHint: 'Search by student name or ID',
                searchText: (s) => '${s.fullName} ${s.studentId} ${s.email ?? ''}',
                filters: [
                  ListFilter('Attention', (s) => AttentionLevel.label(s.attentionLevel)),
                  ListFilter('Status', (s) => s.academicStatus),
                  ListFilter('Program', (s) => s.program),
                  ListFilter('Semester', (s) => s.semester),
                ],
                sorts: [
                  ListSort('Name', (s) => s.fullName),
                  ListSort('Student ID', (s) => s.studentId),
                  ListSort('Attention (worst first)', (s) => AttentionLevel.rank(s.attentionLevel), descending: true),
                  ListSort('Semester', (s) => s.semester),
                ],
                builder: (context, filtered) => LayoutBuilder(
                  builder: (context, constraints) {
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: constraints.maxWidth >= 1024 ? 2 : 1,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 170,
                      ),
                      itemBuilder: (context, index) => _MenteeCard(student: filtered[index]),
                    );
                  },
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

  const _MenteeCard({required this.student});

  Color get _statusColor {
    switch (student.academicStatus) {
      case 'Active':
        return Colors.green;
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
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.accent,
                child: Text(student.fullName[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16), overflow: TextOverflow.ellipsis),
                    Text('ID: ${student.studentId}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  details.isEmpty ? 'Program not recorded' : details,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (student.docId != null) ...[
                cardAction('Courses', () => showDialog(context: context, builder: (_) => _MenteeCoursesDialog(student: student))),
                const SizedBox(width: 8),
              ],
              ElevatedButton(
                onPressed: () => showDialog(context: context, builder: (_) => StudentDetailDialog(student: student)),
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
          ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(20),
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
              if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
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
                  const SizedBox(height: 8),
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
                                  'ID: ${st['studentId'] ?? '-'} • Mentor: ${st['assignedMentorName'] ?? 'not assigned'}'
                                  ' • ${s.grades[st['_docId']]?.summary ?? 'not graded'}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (st['assignedMentorId'] != null)
                            cardAction(
                              'Flag to Mentor',
                              () => showDialog(
                                context: context,
                                builder: (_) => RequestCounsellingDialog(studentDocId: st['_docId'] as String, studentName: '${st['fullName']}'),
                              ),
                            ),
                          const SizedBox(width: 8),
                          cardAction('Profile', () {
                            showDialog(
                              context: context,
                              builder: (_) => StudentDetailDialog(student: StudentModel.fromFirestore(st, st['_docId'] as String)),
                            );
                          }),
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
