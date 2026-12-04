// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../dashboard/shared/marks_breakdown.dart';
import '../../dashboard/shared/filterable_list.dart';
import '../../../../core/constants/app_colors.dart';
import '../../dashboard/shared/summary_stat_card.dart';
import '../data/student_portal_data.dart';
import '../../../core/session/app_session.dart';
import '../../../core/models/section_models.dart';
import '../../../core/services/section_service.dart';
import '../../dashboard/shared/mentoring_widgets.dart';
import '../../dashboard/shared/mentoring_score_widgets.dart';
import '../../../core/models/mentoring_score.dart';

class AcademicProgressPage extends StatelessWidget {
  const AcademicProgressPage({super.key});

  static final _semestersKey = GlobalKey();
  static final _coursesKey = GlobalKey();

  /// Cards scroll to the part of the page they are about.
  void _jump(GlobalKey key) {
    final c = key.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
  }

  @override
  Widget build(BuildContext context) {
    final profile = StudentPortalScope.of(context).profile;
    final semesters = StudentPortalScope.of(context).semesters;
    final creditsCompleted = semesters.fold<int>(0, (sum, s) => sum + s.creditsCompleted);
    final cgpa = double.tryParse(profile.cgpa);
    final (String, String)? standing = cgpa == null
        ? null
        : cgpa >= 3.5
            ? ('Excellent', 'You are maintaining an outstanding academic record. Keep it up.')
            : cgpa >= 3.0
                ? ('Good', 'You are doing well. Talk to your mentor about pushing your results further.')
                : cgpa >= 2.5
                    ? ('Satisfactory', 'Your results are acceptable. Your mentor can help you plan improvements.')
                    : ('Needs Improvement', 'Your results need attention. Please request counselling with your mentor.');

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Academic Progress', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Monitor your cumulative performance, semester records, and course grades.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Summary Stats
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: crossAxisCount, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                children: [
                  SummaryStatCard(title: 'Cumulative GPA (CGPA)', value: profile.cgpa, icon: Icons.school_outlined, onTap: () => _jump(_semestersKey)),
                  SummaryStatCard(title: 'Previous Semester GPA', value: semesters.isEmpty ? '—' : semesters.last.gpa, icon: Icons.trending_up_outlined, onTap: () => _jump(_semestersKey)),
                  SummaryStatCard(title: 'Credits Completed', value: '$creditsCompleted', icon: Icons.task_alt_outlined, onTap: () => _jump(_semestersKey)),
                  SummaryStatCard(title: 'Current Semester', value: profile.semester, icon: Icons.calendar_month_outlined, onTap: () => _jump(_coursesKey)),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Academic standing, worked out from the CGPA (hidden when there is none)
          if (standing != null) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.accent),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars, color: AppColors.textPrimary, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Academic Standing: ${standing.$1}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(standing.$2, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],

          // Semester-wise Performance
          Text('Semester-Wise Performance', key: _semestersKey, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: semesters.isEmpty
                ? const Text('No semester results have been recorded yet.', style: TextStyle(color: AppColors.textSecondary))
                : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: semesters.length,
              separatorBuilder: (context, index) => const Divider(height: 20),
              itemBuilder: (context, index) {
                final sem = semesters[index];
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sem.semester, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        Text('Session: ${sem.academicSession}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('GPA: ${sem.gpa}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                            Text('${sem.creditsCompleted} Credits', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 32),

          // Courses the student is enrolled in this term
          Text('My Courses', key: _coursesKey, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          const _EnrolledCourses(),
          const SizedBox(height: 32),

          // Mentoring score and every change to it
          const Text('My Mentoring Score', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(
            'You started with ${MentoringScore.format(ScoreRules.startScore)}. Grades, risk zones, teacher feedback, proctor records and '
            'mentoring sessions move it. Now: ${MentoringScore.format(profile.mentoringScore)} (${MentoringScore.band(profile.mentoringScore)}).',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (StudentPortalScope.of(context).isLive && AppSession().studentDocId != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.inputBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.containerBorder),
              ),
              child: ScoreHistory(studentDocId: AppSession().studentDocId!, limit: 10),
            ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

/// The course sections the signed-in student is enrolled in, with teachers.
class _EnrolledCourses extends StatefulWidget {
  const _EnrolledCourses();

  @override
  State<_EnrolledCourses> createState() => _EnrolledCoursesState();
}

class _EnrolledCoursesState extends State<_EnrolledCourses> {
  final _stream = SectionService().streamEnrolled();

  @override
  Widget build(BuildContext context) {
    if (!StudentPortalScope.of(context).isLive) {
      return const Text('Demo accounts have no course enrolments.', style: TextStyle(color: AppColors.textSecondary));
    }
    return LiveList<CourseSection>(
      stream: _stream,
      builder: (context, sections) {
        if (sections.isEmpty) {
          return const Text('You are not enrolled in any course sections yet.', style: TextStyle(color: AppColors.textSecondary));
        }
        final me = AppSession().studentDocId;
        return FilterableList<CourseSection>(
          items: sections,
          searchHint: 'Search course or teacher',
          searchText: (s) => '${s.title} ${s.teacherName}',
          filters: [
            ListFilter('Session', (s) => s.session),
            ListFilter('Grade', (s) => s.grades[me]?.letter ?? 'Not graded'),
          ],
          sorts: [
            ListSort('Course', (s) => s.title),
            ListSort('Marks (highest first)', (s) => s.grades[me]?.marks, descending: true),
            ListSort('Teacher', (s) => s.teacherName),
          ],
          builder: (context, shown) => Column(
          children: [
            for (final s in shown)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.containerBorder),
                ),
                // Phones: the grade and "View marks" go under the course name.
                child: LayoutBuilder(builder: (context, box) {
                  final narrow = box.maxWidth < 420;
                  final actions = [
                    _GradeChip(grade: s.grades[AppSession().studentDocId]),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => showMarksBreakdown(context, s, AppSession().studentDocId ?? ''),
                      child: const Text('View marks'),
                    ),
                  ];
                  return Row(
                    crossAxisAlignment: narrow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.menu_book_outlined, color: AppColors.textPrimary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            Text(
                              'Teacher: ${s.teacherName}${s.session.isEmpty ? '' : ' • ${s.session}'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            if (narrow) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: actions)),
                          ],
                        ),
                      ),
                      if (!narrow) ...actions,
                    ],
                  );
                }),
              ),
          ],
          ),
        );
      },
    );
  }
}

/// The student's grade in a course, or "Not graded yet".
class _GradeChip extends StatelessWidget {
  final StudentGrade? grade;
  const _GradeChip({required this.grade});

  @override
  Widget build(BuildContext context) {
    final g = grade;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: g == null ? AppColors.background : AppColors.accent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        g == null ? 'Not graded yet' : g.summary,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: g == null ? AppColors.textSecondary : AppColors.textPrimary),
      ),
    );
  }
}
