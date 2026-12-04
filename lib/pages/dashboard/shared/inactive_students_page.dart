// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/dropout_request.dart';
import '../../../core/models/inactivity.dart';
import '../../../core/services/dropout_service.dart';
import '../../../core/services/inactivity_service.dart';
import '../../../core/services/university_admin_service.dart';
import 'filterable_list.dart';
import 'list_preset.dart';
import 'mentoring_widgets.dart';
import 'student_profile_dialog.dart';
import 'summary_stat_card.dart';

enum _View { watch, archived, applications }

/// Students without recent activity: the watch list, the students archived
/// for being inactive, and their applications to return (Proctor decides).
class InactiveStudentsPage extends StatefulWidget {
  const InactiveStudentsPage({super.key});

  @override
  State<InactiveStudentsPage> createState() => _InactiveStudentsPageState();
}

class _InactiveStudentsPageState extends State<InactiveStudentsPage> {
  final _students = UniversityAdminService().streamStudents();
  final _archived = UniversityAdminService().streamStudents(archived: true);
  final _applications = InactivityService().streamForReview();
  final _drops = DropoutService().streamForReview();
  _View _view = InactivityService().isProctor ? _View.applications : _View.watch;
  ListPreset? _preset;

  static List<Map<String, dynamic>> _maps(QuerySnapshot? s) =>
      [for (final d in s?.docs ?? const <QueryDocumentSnapshot>[]) {...(d.data() as Map<String, dynamic>), '_docId': d.id}];

  void _show(_View view, [Map<String, String> filters = const {}]) => setState(() {
        _view = view;
        _preset = ListPreset(filters);
      });

  @override
  Widget build(BuildContext context) {
    final proctor = InactivityService().isProctor;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MentoringHeader(
            title: 'Inactive Students',
            description: 'A student is active when they sign in, complete a mentoring meeting or get marks. '
                'After ${Inactivity.watchDays} days without any of these they are watched; after ${Inactivity.dropDays} days their mentor may ask the Department Head to drop them.',
          ),
          StreamBuilder<QuerySnapshot>(
            stream: _students,
            builder: (context, all) => StreamBuilder<QuerySnapshot>(
              stream: _archived,
              builder: (context, archivedSnap) => StreamBuilder<List<ReactivationRequest>>(
                stream: _applications,
                builder: (context, apps) => StreamBuilder<List<DropoutRequest>>(
                  stream: _drops,
                  builder: (context, drops) {
                    final error = all.error ?? archivedSnap.error ?? apps.error ?? drops.error;
                    if (error != null) return Text('Could not load: ${errorText(error)}', style: const TextStyle(color: Colors.red));
                    if (!all.hasData || !archivedSnap.hasData || !apps.hasData || !drops.hasData) {
                      return const SkeletonPage(cards: 5);
                    }
                    final watched = _maps(all.data).where((s) => Inactivity.isWatched(Inactivity.label(s))).toList();
                    final archived = _maps(archivedSnap.data).where((s) => s['archiveKind'] == archiveKindInactive).toList();
                    final requests = apps.data!;
                    final pendingDrops = {for (final r in drops.data!) if (r.isPending && r.isInactive) r.studentDocId};
                    int count(String l) => watched.where((s) => Inactivity.label(s) == l).length;
                    final waiting = requests.where((r) => r.isPending).length;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatCardGrid(maxColumns: 5, children: [
                          SummaryStatCard(title: Inactivity.quiet, value: '${count(Inactivity.quiet)}', icon: Icons.visibility_outlined, onTap: () => _show(_View.watch, {PresetKey.activity: Inactivity.quiet})),
                          SummaryStatCard(title: Inactivity.inactive, value: '${count(Inactivity.inactive)}', icon: Icons.hourglass_bottom, tone: StatTone.warning, onTap: () => _show(_View.watch, {PresetKey.activity: Inactivity.inactive})),
                          SummaryStatCard(title: Inactivity.longInactive, value: '${count(Inactivity.longInactive)}', icon: Icons.person_off_outlined, tone: StatTone.risk, onTap: () => _show(_View.watch, {PresetKey.activity: Inactivity.longInactive})),
                          SummaryStatCard(title: 'Archived as inactive', value: '${archived.length}', icon: Icons.inventory_2_outlined, onTap: () => _show(_View.archived)),
                          SummaryStatCard(title: 'Applied to return', value: '$waiting', icon: Icons.assignment_return_outlined, onTap: () => _show(_View.applications, {PresetKey.status: ReactivationRequest.pending})),
                        ]),
                        const SizedBox(height: 24),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedButton<_View>(
                            segments: [
                              ButtonSegment(value: _View.watch, label: Text('Watch list (${watched.length})')),
                              ButtonSegment(value: _View.archived, label: Text('Archived (${archived.length})')),
                              ButtonSegment(value: _View.applications, label: Text('Applications ($waiting)')),
                            ],
                            selected: {_view},
                            onSelectionChanged: (v) => _show(v.first),
                          ),
                        ),
                        const SizedBox(height: 20),
                        switch (_view) {
                          _View.watch => _watchList(watched, pendingDrops),
                          _View.archived => _archivedList(archived, proctor),
                          _View.applications => _applicationList(requests, proctor),
                        },
                      ],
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

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: child,
      );

  Widget _entry({required String title, required String subtitle, required List<Widget> actions, Widget? badge}) => _card(
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [?badge, ...actions]),
          ],
        ),
      );

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      );

  String _since(Map<String, dynamic> s) {
    final t = Inactivity.lastActive(s);
    return t == null ? 'unknown' : formatDate(t);
  }

  Widget _watchList(List<Map<String, dynamic>> students, Set<String> pendingDrops) => FilterableList<Map<String, dynamic>>(
        key: const ValueKey('watch'),
        preset: _preset,
        items: students,
        searchHint: 'Search name or ID',
        searchText: (s) => '${s['fullName']} ${s['studentId']} ${s['assignedMentorName'] ?? ''}',
        filters: [
          ListFilter(PresetKey.activity, (s) => Inactivity.label(s), groups: const {Inactivity.anyInactive: Inactivity.isInactive}),
          ListFilter(PresetKey.department, (s) => '${s['department'] ?? ''}'),
          ListFilter('Mentor', (s) => '${s['assignedMentorName'] ?? 'No mentor'}'),
          ListFilter('Batch', (s) => '${s['batch'] ?? ''}'),
        ],
        sorts: [
          ListSort('Longest inactive first', (s) => Inactivity.days(s), descending: true),
          ListSort('Name', (s) => s['fullName'] as String?),
          ListSort('Student ID', (s) => s['studentId'] as String?),
        ],
        builder: (context, shown) => MentoringSection(
          title: 'Under watch (${shown.length})',
          emptyMessage: 'Every student has been active in the last ${Inactivity.watchDays} days.',
          children: [
            for (final s in shown)
              _entry(
                title: '${s['fullName']} (${s['studentId']})',
                subtitle: '${Inactivity.days(s)} days without activity (last: ${_since(s)}) • Mentor: ${s['assignedMentorName'] ?? 'none'} • ${s['department'] ?? ''}',
                badge: pendingDrops.contains(s['_docId'])
                    ? _pill('Drop requested', Colors.deepOrange.shade700)
                    : _pill(Inactivity.label(s), Inactivity.isInactive(Inactivity.label(s)) ? Colors.red.shade700 : Colors.amber.shade900),
                actions: [cardAction('Profile', () => showStudentProfile(context, s['_docId'] as String))],
              ),
          ],
        ),
      );

  Widget _archivedList(List<Map<String, dynamic>> students, bool proctor) => FilterableList<Map<String, dynamic>>(
        key: const ValueKey('archived'),
        preset: _preset,
        items: students,
        searchHint: 'Search name or ID',
        searchText: (s) => '${s['fullName']} ${s['studentId']}',
        filters: [
          ListFilter(PresetKey.department, (s) => '${s['department'] ?? ''}'),
          ListFilter('Batch', (s) => '${s['batch'] ?? ''}'),
          ListFilter('Program', (s) => '${s['program'] ?? ''}'),
        ],
        sorts: [
          ListSort('Newest first', (s) => (s['archivedAt'] as Timestamp?)?.toDate(), descending: true),
          ListSort('Name', (s) => s['fullName'] as String?),
          ListSort('Student ID', (s) => s['studentId'] as String?),
        ],
        builder: (context, shown) => MentoringSection(
          title: 'Archived as inactive (${shown.length})',
          emptyMessage: 'No students have been dropped for being inactive.',
          children: [
            for (final s in shown)
              _entry(
                title: '${s['fullName']} (${s['studentId']})',
                subtitle: 'Dropped ${s['archivedAt'] is Timestamp ? formatDate((s['archivedAt'] as Timestamp).toDate()) : ''} • ${s['department'] ?? ''}\n${s['archiveReason'] ?? ''}',
                actions: [
                  cardAction('Profile', () => showStudentProfile(context, s['_docId'] as String)),
                  if (proctor)
                    cardAction(
                      'Reactivate',
                      () => showTextPrompt(
                        context,
                        title: 'Reactivate ${s['fullName']}',
                        hint: 'Note (optional), e.g. applied in person',
                        submitLabel: 'Reactivate',
                        required: false,
                        successMessage: 'Student reactivated. The department has been asked to assign a mentor.',
                        onSubmit: (note) => InactivityService().reactivate(s['_docId'] as String, note: note),
                      ),
                      primary: true,
                    ),
                ],
              ),
          ],
        ),
      );

  Widget _applicationList(List<ReactivationRequest> requests, bool proctor) => FilterableList<ReactivationRequest>(
        key: const ValueKey('applications'),
        preset: _preset,
        items: requests,
        searchHint: 'Search name or ID',
        searchText: (r) => '${r.studentName} ${r.studentId} ${r.reason}',
        filters: [
          ListFilter(PresetKey.status, (r) => r.status, options: const [ReactivationRequest.pending, ReactivationRequest.approved, ReactivationRequest.declined]),
        ],
        sorts: [
          ListSort('Newest first', (r) => r.createdAt, descending: true),
          ListSort('Student', (r) => r.studentName),
        ],
        builder: (context, shown) => MentoringSection(
          title: 'Applications to return (${shown.length})',
          emptyMessage: 'No applications yet. Dropped students apply when they sign in.',
          children: [
            for (final r in shown)
              _entry(
                title: '${r.studentName} (${r.studentId})',
                subtitle: '${r.createdAt == null ? '' : '${formatDateTime(r.createdAt!)} • '}${r.reason}'
                    '${r.isPending ? '' : '\n${r.status} by ${r.decidedByName ?? 'Proctor'}${(r.decisionNote ?? '').isEmpty ? '' : ': ${r.decisionNote}'}'}',
                badge: StatusChip(r.status),
                actions: [
                  cardAction('Profile', () => showStudentProfile(context, r.studentDocId)),
                  if (proctor && r.isPending) ...[
                    cardAction(
                      'Decline',
                      () => showTextPrompt(
                        context,
                        title: 'Decline ${r.studentName}',
                        hint: 'Why is this declined? The student reads this. *',
                        submitLabel: 'Decline',
                        successMessage: 'Application declined.',
                        onSubmit: (note) => InactivityService().decide(r, approve: false, note: note),
                      ),
                      danger: true,
                    ),
                    cardAction(
                      'Approve',
                      () => showTextPrompt(
                        context,
                        title: 'Approve ${r.studentName}',
                        hint: 'Note (optional)',
                        submitLabel: 'Approve',
                        required: false,
                        successMessage: 'Student reactivated. The department has been asked to assign a mentor.',
                        onSubmit: (note) => InactivityService().decide(r, approve: true, note: note),
                      ),
                      primary: true,
                    ),
                  ],
                ],
              ),
          ],
        ),
      );
}

/// What a dropped student sees instead of the portal: apply to continue.
class StudiesPausedPage extends StatefulWidget {
  final VoidCallback onSignOut;
  const StudiesPausedPage({super.key, required this.onSignOut});

  @override
  State<StudiesPausedPage> createState() => _StudiesPausedPageState();
}

class _StudiesPausedPageState extends State<StudiesPausedPage> {
  final _mine = InactivityService().streamMine();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: StreamBuilder<List<ReactivationRequest>>(
                  stream: _mine,
                  builder: (context, snap) {
                    final requests = snap.data ?? const <ReactivationRequest>[];
                    final pending = requests.any((r) => r.isPending);
                    final declined = requests.where((r) => r.status == ReactivationRequest.declined).firstOrNull;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLogo(size: 80),
                        const SizedBox(height: 12),
                        const Icon(Icons.pause_circle_outline, size: 40),
                        const SizedBox(height: 16),
                        const Text('Your studies are paused', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text(
                          'You were inactive for more than two months, so your department paused your studies. '
                          'To continue, apply to the Proctor. Once approved, your department gives you a new mentor.',
                          textAlign: TextAlign.center,
                          style: TextStyle(height: 1.5),
                        ),
                        const SizedBox(height: 20),
                        if (pending)
                          const Text('Your application is waiting for the Proctor.', style: TextStyle(fontWeight: FontWeight.w700))
                        else ...[
                          if (declined != null) ...[
                            Text('Your last application was declined: ${declined.decisionNote ?? ''}', textAlign: TextAlign.center, style: TextStyle(color: Colors.red.shade800)),
                            const SizedBox(height: 12),
                          ],
                          headerButton(
                            'Apply to continue',
                            Icons.assignment_return_outlined,
                            () => showTextPrompt(
                              context,
                              title: 'Apply to continue your studies',
                              hint: 'Why were you inactive, and why do you want to continue? *',
                              submitLabel: 'Send to the Proctor',
                              successMessage: 'Application sent.',
                              onSubmit: InactivityService().apply,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextButton(onPressed: widget.onSignOut, child: const Text('Sign out')),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
}
