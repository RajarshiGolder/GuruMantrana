// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/widgets/skeleton.dart';
import 'package:flutter/services.dart';
import '../../../core/services/guardian_card_service.dart';
import '../../../core/services/university_admin_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/auth/rbac_models.dart';
import '../../../core/auth/rbac_service.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/models/section_models.dart';
import '../../../core/services/mentoring_service.dart';
import '../../../core/services/section_service.dart';
import '../../../core/session/app_session.dart';
import 'marks_breakdown.dart';
import 'mentoring_score_widgets.dart';
import '../../../core/models/mentoring_score.dart';
import '../../../core/services/mentoring_score_service.dart';
import 'mentoring_widgets.dart';
import 'guardian_message_dialog.dart';
import '../../../core/models/student_figures.dart';
import '../../../core/services/guardian_message_service.dart';

/// Opens a student's full profile.
///
/// Who sees what:
/// - The student's mentor, and staff who manage student records
///   (coordinators, admins): everything, including family income, fees and
///   the mentoring history.
/// - Anyone else allowed to open it (a course teacher): the academic profile:
///   personal contact, guardians' names and contacts, program, previous
///   academics, semester results, courses and marks.
Future<void> showStudentProfile(BuildContext context, String studentDocId) =>
    showDialog(context: context, builder: (_) => StudentProfileDialog(studentDocId: studentDocId));

class StudentProfileDialog extends StatelessWidget {
  final String studentDocId;
  const StudentProfileDialog({super.key, required this.studentDocId});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 820),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('students').doc(studentDocId).snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(padding: const EdgeInsets.all(32), child: Text('Could not load this student: ${errorText(snap.error!)}'));
            }
            if (!snap.hasData) {
              return const SizedBox(height: 240, child: Padding(padding: EdgeInsets.all(24), child: SkeletonForm()));
            }
            final d = snap.data!.data();
            if (d == null) {
              return const Padding(padding: EdgeInsets.all(32), child: Text('This student record no longer exists.'));
            }
            final isMentor = d['assignedMentorId'] != null && d['assignedMentorId'] == AppSession().userId;
            final rbac = RbacService();
            // Mentors, record managers and the oversight roles see everything.
            final full = isMentor ||
                rbac.can('students', RbacAction.edit) ||
                (rbac.hasRole && {RbacService.proctorId, RbacService.deptHeadId}.contains(rbac.currentRole.id));
            return _Profile(docId: studentDocId, d: d, full: full);
          },
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> d;
  final bool full;
  const _Profile({required this.docId, required this.d, required this.full});

  String _s(String key) {
    final v = d[key];
    if (v == null) return '—';
    if (v is Timestamp) return formatDate(v.toDate());
    final text = '$v'.trim();
    return text.isEmpty ? '—' : text;
  }

  @override
  Widget build(BuildContext context) {
    final level = effectiveAttentionLevel(d);
    final attention = StudentAttention.fromMap(d['attention']);
    final name = _s('fullName');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(28, 24, 16, 20),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.accent,
                child: Text(name == '—' ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${_s('studentId')} • ${_s('program')} • ${_s('department')}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _pill(_s('studentStatus'), Colors.green),
                        MentoringScoreBadge(score: MentoringScore.of(d)),
                        if (level != AttentionLevel.none) _pill(AttentionLevel.label(level), AttentionLevel.color(level)),
                        _pill('Mentor: ${d['assignedMentorName'] ?? 'not assigned'}', AppColors.textSecondary),
                        if (!full) _pill('Academic view', Colors.blueGrey),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (attention.reasons.isNotEmpty || d['studentStatus'] == 'Requires Attention')
                  _Block(
                    title: 'Needs attention',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final r in attention.reasons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(children: [
                              Icon(Icons.circle, size: 9, color: AttentionLevel.color(r.level)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(r.text, style: const TextStyle(fontSize: 13))),
                            ]),
                          ),
                        if (d['studentStatus'] == 'Requires Attention')
                          const Text('Marked "Requires Attention" by staff.', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                _Block(
                  title: 'Personal information',
                  child: _Fields({
                    'Email': _s('email'),
                    'Contact number': _s('contactNumber'),
                    'Date of birth': _s('dateOfBirth'),
                    'Present address': _s('presentAddress'),
                    'Permanent address': _s('permanentAddress'),
                  }),
                ),
                _Block(
                  title: 'Guardians',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _guardian('Father', 'father')),
                      const SizedBox(width: 24),
                      Expanded(child: _guardian('Mother', 'mother')),
                    ],
                  ),
                ),
                if (full)
                  _Block(
                    title: 'Guardian portal access',
                    child: _GuardianAccess(docId: docId, code: d['guardianCode'] as String?),
                  ),
                _Block(
                  title: 'Program',
                  child: _Fields({
                    'Department': _s('department'),
                    'Program': _s('program'),
                    'Batch': _s('batch'),
                    'Session': _s('session'),
                    'Current semester': _s('currentSemester'),
                    'Admission date': _s('admissionDate'),
                    'CGPA': StudentFigures.format(StudentFigures.cgpa(d)),
                    'Credits completed': StudentFigures.format(StudentFigures.creditsCompleted(d)),
                    if (full) 'Fee due': StudentFigures.format(StudentFigures.feeDue(d)),
                    'ID card expiry': StudentFigures.date(StudentFigures.idExpiry(d)),
                  }),
                ),
                _Block(
                  title: 'Previous academics',
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _exam('SSC / Equivalent', 'ssc')),
                      const SizedBox(width: 24),
                      Expanded(child: _exam('HSC / Equivalent', 'hsc')),
                    ],
                  ),
                ),
                _Block(title: 'Semester results', child: _semesters()),
                _Block(title: 'Mentoring score', child: _ScoreBlock(docId: docId, student: d)),
                _Block(title: 'Courses & marks', child: _Courses(docId: docId)),
                if (full) _Block(title: 'Fees & waivers', child: _fees()),
                if (full) _Block(title: 'Mentoring history', child: _Mentoring(docId: docId)),
                if (full)
                  _Block(
                    title: 'Messages to guardians',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The mentor can message this student's guardians.
                        if (d['assignedMentorId'] != null && d['assignedMentorId'] == AppSession().userId && GuardianMessageService().canSend) ...[
                          cardAction('Message guardians', () => showGuardianMessageDialog(context, {docId: d}, preselect: {docId}), primary: true),
                          const SizedBox(height: 12),
                        ],
                        GuardianMessageHistory(studentDocId: docId),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _guardian(String label, String prefix) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 6),
          _Fields({
            'Name': _s('${prefix}Name'),
            'Contact': _s('${prefix}Contact'),
            'Email': _s('${prefix}Email'),
            if (full) 'Occupation': _s('${prefix}Occupation'),
            if (full) 'Monthly income': _s('${prefix}Income'),
          }, columns: 1),
        ],
      );

  Widget _exam(String label, String prefix) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 6),
          _Fields({
            'Institution': _s('${prefix}Institution'),
            'Board': _s('${prefix}Board'),
            'Group': _s('${prefix}Group'),
            'Passing year': _s('${prefix}PassingYear'),
            'GPA': _s('${prefix}Gpa'),
            'Roll / Reg.': '${_s('${prefix}Roll')} / ${_s('${prefix}Reg')}',
          }, columns: 1),
        ],
      );

  Widget _semesters() {
    final rows = (d['semesters'] as List? ?? const []).whereType<Map>().toList();
    if (rows.isEmpty) return const _Empty('No semester results recorded.');
    return _Table(
      header: const ['Semester', 'Credits taken', 'Credits completed', 'Courses completed', 'SGPA'],
      rows: [
        for (final r in rows)
          ['${r['semesterName'] ?? '—'}', '${r['creditTaken'] ?? '—'}', '${r['creditCompleted'] ?? '—'}', '${r['coursesCompleted'] ?? '—'}', '${r['sgpa'] ?? '—'}'],
      ],
    );
  }

  Widget _fees() {
    final fees = (d['feeSectors'] as List? ?? const []).whereType<Map>().toList();
    final waivers = (d['waivers'] as List? ?? const []).whereType<Map>().toList();
    if (fees.isEmpty && waivers.isEmpty) return const _Empty('No fee records or waivers.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fees.isNotEmpty)
          _Table(
            header: const ['Fee sector', 'Total charge', 'Paid', 'Due'],
            rows: [
              for (final f in fees)
                () {
                  final total = num.tryParse('${f['totalCharge'] ?? ''}');
                  final paid = num.tryParse('${f['paidAmount'] ?? ''}');
                  return [
                    '${f['sector'] ?? '—'}',
                    '${f['totalCharge'] ?? '—'}',
                    '${f['paidAmount'] ?? '—'}',
                    total == null ? '—' : '${total - (paid ?? 0)}',
                  ];
                }(),
            ],
          ),
        if (waivers.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Table(
            header: const ['Waiver / scholarship', 'Amount'],
            rows: [for (final w in waivers) ['${w['type'] ?? '—'}', '${w['amount'] ?? '—'}']],
          ),
        ],
      ],
    );
  }

  static Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      );
}

/// A titled section of the profile.
/// The student's guardian access code: hidden until "Show", copyable, and
/// replaceable by staff who may edit students (the old code stops working).
class _GuardianAccess extends StatefulWidget {
  final String docId;
  final String? code;
  const _GuardianAccess({required this.docId, required this.code});

  @override
  State<_GuardianAccess> createState() => _GuardianAccessState();
}

class _GuardianAccessState extends State<_GuardianAccess> {
  late String? _code = widget.code;
  bool _shown = false;
  bool _busy = false;

  Future<void> _regenerate() async {
    final has = _code?.isNotEmpty == true;
    if (has) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Make a new access code?'),
          content: const Text('The current code stops working immediately. Give the new code to the guardians.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Make new code')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      final code = await UniversityAdminService().regenerateGuardianCode(widget.docId);
      if (!mounted) return;
      setState(() {
        _code = code;
        _shown = true;
      });
      showResult(context, has ? 'New guardian access code made. The old one no longer works.' : 'Guardian access code created.');
    } catch (e) {
      if (mounted) showResult(context, errorText(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    final has = code != null && code.isNotEmpty;
    final canEdit = RbacService().can('students', RbacAction.edit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Guardians open the guardian portal with the Student ID and this code. Share it only with the student\'s guardians.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                !has ? 'No code yet' : (_shown ? GuardianCardService.formatCode(code) : '••••-••••'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 2, fontFamily: 'monospace'),
              ),
            ),
            if (has) cardAction(_shown ? 'Hide' : 'Show', () => setState(() => _shown = !_shown)),
            if (has)
              cardAction('Copy', () async {
                await Clipboard.setData(ClipboardData(text: GuardianCardService.formatCode(code)));
                if (context.mounted) showResult(context, 'Access code copied.');
              }),
            if (canEdit) cardAction(_busy ? 'Working…' : (has ? 'Make new code' : 'Create code'), _busy ? () {} : _regenerate, primary: !has),
          ],
        ),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  final String title;
  final Widget child;
  const _Block({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}

/// Label / value pairs laid out in columns.
class _Fields extends StatelessWidget {
  final Map<String, String> fields;
  final int columns;
  const _Fields(this.fields, {this.columns = 3});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth < 520 ? 1 : columns;
          final width = (c.maxWidth - (cols - 1) * 16) / cols;
          return Wrap(
            spacing: 16,
            runSpacing: 10,
            children: [
              for (final e in fields.entries)
                SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.key, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      SelectableText(e.value, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

class _Table extends StatelessWidget {
  final List<String> header;
  final List<List<String>> rows;
  const _Table({required this.header, required this.rows});

  @override
  Widget build(BuildContext context) => Table(
        border: const TableBorder(horizontalInside: BorderSide(color: AppColors.border)),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.background),
            children: [
              for (final h in header)
                Padding(padding: const EdgeInsets.all(8), child: Text(h, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
            ],
          ),
          for (final r in rows)
            TableRow(children: [
              for (final v in r) Padding(padding: const EdgeInsets.all(8), child: Text(v, style: const TextStyle(fontSize: 13))),
            ]),
        ],
      );
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);

  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary));
}

/// The student's course sections with grades and a marks breakdown.
class _Courses extends StatefulWidget {
  final String docId;
  const _Courses({required this.docId});

  @override
  State<_Courses> createState() => _CoursesState();
}

class _CoursesState extends State<_Courses> {
  late final _stream = SectionService().streamForStudent(widget.docId);

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CourseSection>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return Text('Could not load courses: ${errorText(snap.error!)}', style: const TextStyle(color: Colors.red));
          if (!snap.hasData) return const SkeletonLines();
          final sections = snap.data!;
          if (sections.isEmpty) return const _Empty('Not enrolled in any course sections.');
          return Column(
            children: [
              for (final s in sections)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text('Teacher: ${s.teacherName}${s.session.isEmpty ? '' : ' • ${s.session}'}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Text(s.grades[widget.docId]?.summary ?? 'Not graded', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      TextButton(onPressed: () => showMarksBreakdown(context, s, widget.docId), child: const Text('View marks')),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

/// Counselling requests and meetings with this student (full view only).
class _Mentoring extends StatefulWidget {
  final String docId;
  const _Mentoring({required this.docId});

  @override
  State<_Mentoring> createState() => _MentoringState();
}

class _MentoringState extends State<_Mentoring> {
  late final _requests = MentoringService().streamRequestsForStudent(widget.docId);
  late final _meetings = MentoringService().streamMeetingsForStudent(widget.docId);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StreamBuilder<List<MentoringMeeting>>(
            stream: _meetings,
            builder: (context, snap) {
              if (!snap.hasData) return const SkeletonLines();
              final list = snap.data!;
              if (list.isEmpty) return const _Empty('No meetings yet.');
              return Column(children: [for (final m in list) Padding(padding: const EdgeInsets.only(bottom: 8), child: MeetingCard(meeting: m, showStudent: false, showMentor: true))]);
            },
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<CounsellingRequest>>(
            stream: _requests,
            builder: (context, snap) {
              if (!snap.hasData) return const SkeletonLines();
              final list = snap.data!;
              if (list.isEmpty) return const _Empty('No counselling requests.');
              return Column(
                children: [for (final r in list) Padding(padding: const EdgeInsets.only(bottom: 8), child: CounsellingRequestCard(request: r, showStudent: false, showMentor: true))],
              );
            },
          ),
        ],
      );
}

/// The mentoring score, its history and (for teachers / the Proctor) the
/// buttons that add to it.
class _ScoreBlock extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> student;
  const _ScoreBlock({required this.docId, required this.student});

  @override
  State<_ScoreBlock> createState() => _ScoreBlockState();
}

class _ScoreBlockState extends State<_ScoreBlock> {
  late final Future<bool> _canFeedback = MentoringScoreService().canGiveFeedback(widget.student, widget.docId);

  @override
  Widget build(BuildContext context) {
    final score = MentoringScore.of(widget.student);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(MentoringScore.format(score), style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: MentoringScore.color(score))),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${MentoringScore.band(score)} • started at ${MentoringScore.format(ScoreRules.startScore)}. '
                'Grades, risk zones, teacher feedback, proctor records and mentoring sessions move it.',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FutureBuilder<bool>(
              future: _canFeedback,
              builder: (context, snap) => snap.data == true
                  ? cardAction('Give feedback', () => showTeacherFeedbackDialog(context, widget.docId, widget.student), primary: true)
                  : const SizedBox.shrink(),
            ),
            if (MentoringScoreService().canAddProctorRecord)
              cardAction('Add proctor record', () => showProctorRecordDialog(context, widget.docId, widget.student), primary: true),
          ],
        ),
        const SizedBox(height: 8),
        ScoreHistory(studentDocId: widget.docId, limit: 8),
      ],
    );
  }
}
