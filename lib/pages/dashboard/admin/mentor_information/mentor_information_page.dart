// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/models/attention.dart';
import '../../../../core/models/mentoring_score.dart';
import '../../../../core/models/student_counts.dart';
import '../../../../core/services/university_admin_service.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/list_preset.dart';
import '../../shared/empty_state.dart';
import '../../shared/filterable_list.dart';

/// Read-only view of the teachers who mentor students and their mentee
/// load, for roles that oversee mentoring (Department Head, Proctor, …).
class MentorInformationPage extends StatefulWidget {
  const MentorInformationPage({super.key});

  @override
  State<MentorInformationPage> createState() => _MentorInformationPageState();
}

class _MentorStats {
  final String id;
  final Map<String, dynamic> d;
  final int mentees;
  final int atRisk;
  final int serious;
  final double? avgScore;
  _MentorStats(this.id, this.d, this.mentees, this.atRisk, this.serious, this.avgScore);
  String s(String k) => '${d[k] ?? ''}'.trim();
}

class _MentorInformationPageState extends State<MentorInformationPage> {
  ListPreset? _preset = DashboardNav.take('Mentor Information');
  void _show(Map<String, String> filters) => setState(() => _preset = ListPreset(filters));

  final _mentors = UniversityAdminService().streamMentors();

  /// No student list is downloaded: totals are counted on the server, and
  /// only at-risk students (a small share) are read, for the risk columns.
  final _counts = UniversityAdminService().studentCounts();
  final _atRisk = UniversityAdminService().atRiskStudents();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Mentor Information',
            description: 'Teachers who mentor students, their departments and how their mentees are doing.',
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _mentors,
            builder: (context, mentorSnap) => FutureBuilder<List<Object?>>(
              future: () async {
                if (!mentorSnap.hasData) return const <Object?>[];
                final ids = [for (final m in mentorSnap.data!.docs) m.id];
                return Future.wait<Object?>([_counts, _atRisk, UniversityAdminService().menteeStats(ids)]);
              }(),
              builder: (context, dataSnap) {
                if (mentorSnap.hasError || dataSnap.hasError) {
                  return Text('Could not load: ${mentorSnap.error ?? dataSnap.error}', style: const TextStyle(color: Colors.red));
                }
                if (!mentorSnap.hasData || !dataSnap.hasData || dataSnap.data!.isEmpty) {
                  return const SkeletonPage(table: true);
                }
                final counts = dataSnap.data![0] as StudentCounts?;
                final atRisk = [for (final d in dataSnap.data![1] as List<QueryDocumentSnapshot<Map<String, dynamic>>>) d.data()];
                final stats = dataSnap.data![2] as Map<String, MenteeStats>;
                final mentors = [
                  for (final m in mentorSnap.data!.docs)
                    () {
                      final levels = [for (final s in atRisk) if (s['assignedMentorId'] == m.id) effectiveAttentionLevel(s)];
                      final st = stats[m.id];
                      return _MentorStats(
                        m.id,
                        m.data() as Map<String, dynamic>,
                        st?.mentees ?? 0,
                        levels.where(AttentionLevel.isAtRisk).length,
                        levels.where((l) => l == AttentionLevel.serious).length,
                        st?.averageScore,
                      );
                    }(),
                ];
                final active = mentors.where((m) => (m.s('employmentStatus').isEmpty ? 'Active' : m.s('employmentStatus')) == 'Active').length;
                final assigned = counts?.assigned ?? 0;
                final unassigned = counts?.unassigned ?? 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final count = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
                        return GridView(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: SummaryStatCard.height),
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
                          children: [
                            SummaryStatCard(title: 'Total Mentors', value: '${mentors.length}', icon: Icons.people_outline, onTap: () => _show({})),
                            SummaryStatCard(title: 'Active Mentors', value: '$active', icon: Icons.how_to_reg_outlined, onTap: () => _show({PresetKey.status: 'Active'})),
                            SummaryStatCard(title: 'Assigned Students', value: '$assigned', icon: Icons.assignment_ind_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.assigned})),
                            SummaryStatCard(title: 'Unassigned Students', value: '$unassigned', icon: Icons.person_off_outlined, onTap: DashboardNav.students({PresetKey.mentor: PresetKey.unassigned})),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    if (mentors.isEmpty)
                      const EmptyState(icon: Icons.menu_book_outlined, message: 'No teachers in your scope yet.')
                    else
                      FilterableList<_MentorStats>(
                        preset: _preset,
                        items: mentors,
                        searchHint: 'Search name, email, employee ID',
                        searchText: (m) => '${m.s('fullName')} ${m.s('email')} ${m.s('employeeId')} ${m.s('designation')} ${m.s('department')}',
                        filters: [
                          ListFilter('Department', (m) => m.s('department')),
                          ListFilter('Designation', (m) => m.s('designation')),
                          ListFilter('Status', (m) => m.s('employmentStatus').isEmpty ? 'Active' : m.s('employmentStatus')),
                          ListFilter('Mentees', (m) => m.mentees == 0 ? 'No mentees' : 'Has mentees'),
                          ListFilter('Serious-risk mentees', (m) => m.serious > 0 ? 'Has serious-risk mentees' : 'None'),
                        ],
                        sorts: [
                          ListSort('Name', (m) => m.s('fullName')),
                          ListSort('Mentees (most first)', (m) => m.mentees, descending: true),
                          ListSort('At-risk mentees (most first)', (m) => m.atRisk, descending: true),
                          ListSort('Serious-risk mentees (most first)', (m) => m.serious, descending: true),
                          ListSort('Mentees\' average score (lowest first)', (m) => m.avgScore),
                          ListSort('Department', (m) => m.s('department')),
                          ListSort('Designation', (m) => m.s('designation')),
                          ListSort('Employee ID', (m) => m.s('employeeId')),
                        ],
                        builder: (context, shown) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(AppColors.background),
                            columns: const [
                              DataColumn(label: Text('Mentor', style: TextStyle(fontWeight: FontWeight.w600))),
                              DataColumn(label: Text('Department', style: TextStyle(fontWeight: FontWeight.w600))),
                              DataColumn(label: Text('Contact', style: TextStyle(fontWeight: FontWeight.w600))),
                              DataColumn(label: Text('Mentees', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                              DataColumn(label: Text('At risk', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                              DataColumn(label: Text('Serious', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                              DataColumn(label: Text('Avg. score', style: TextStyle(fontWeight: FontWeight.w600)), numeric: true),
                            ],
                            rows: [
                              for (final m in shown)
                                DataRow(cells: [
                                  DataCell(Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.s('fullName'), style: const TextStyle(fontWeight: FontWeight.w600)),
                                      Text(m.s('designation'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                  )),
                                  DataCell(Text(m.s('department').isEmpty ? '—' : m.s('department'))),
                                  DataCell(Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.s('email'), style: const TextStyle(fontSize: 12)),
                                      Text(m.s('phone'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                  )),
                                  DataCell(Text('${m.mentees}')),
                                  DataCell(Text('${m.atRisk}', style: TextStyle(color: m.atRisk > 0 ? Colors.orange : null))),
                                  DataCell(Text('${m.serious}', style: TextStyle(color: m.serious > 0 ? Colors.red : null, fontWeight: m.serious > 0 ? FontWeight.w700 : null))),
                                  DataCell(Text(m.avgScore == null ? '—' : MentoringScore.format(m.avgScore!))),
                                ]),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
