// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/session/app_session.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/inactivity.dart';
import '../../../core/models/student_figures.dart';
import '../models/student_portal_models.dart';
import 'student_portal_demo_data.dart';

/// Everything the Student Portal shows about the signed-in student.
class StudentPortalData {
  final StudentPortalProfile profile;
  final List<StudentSemesterRecord> semesters;

  /// When the current mentor was assigned, or "—".
  final String mentorAssignedDate;

  /// False for demo logins, which have no student record.
  final bool isLive;

  /// Automatic attention status from assessment marks.
  final StudentAttention attention;

  /// True when the student was archived for being inactive.
  final bool paused;

  /// The student's own record, for editing their contact details.
  final Map<String, dynamic> record;

  const StudentPortalData({
    this.record = const {},
    this.paused = false,
    required this.profile,
    required this.semesters,
    required this.isLive,
    this.mentorAssignedDate = '—',
    this.attention = StudentAttention.clear,
  });

  static const demo = StudentPortalData(
    profile: StudentPortalDemoData.profile,
    semesters: [],
    isLive: false,
  );

  /// Live data for the signed-in student: their record from `students` plus
  /// their mentor's contact details. Demo logins get [demo].
  static Stream<StudentPortalData> stream() {
    final studentDocId = AppSession().studentDocId;
    final universityId = AppSession().universityId;
    if (studentDocId == null || studentDocId.isEmpty) return Stream.value(demo);

    final firestore = FirebaseFirestore.instance;
    return firestore.collection('students').doc(studentDocId).snapshots().asyncMap((snap) async {
      final data = snap.data();
      // A record from another university is treated as missing.
      if (data == null || data['universityId'] != universityId) {
        throw StateError('Your student record could not be found. Contact your department.');
      }

      Map<String, dynamic> mentor = const {};
      final mentorId = data['assignedMentorId'] as String?;
      if (mentorId != null && mentorId.isNotEmpty) {
        final mentorSnap = await firestore.collection('users').doc(mentorId).get();
        final mentorData = mentorSnap.data();
        if (mentorData != null && mentorData['universityId'] == universityId) mentor = mentorData;
      }

      final semesters = _semesters(data);
      return StudentPortalData(
        record: data,
        // A CGPA entered on the record (e.g. from the university system)
        // wins over the one worked out from semester results.
        profile: _profile(data, mentor, mentorId,
            StudentFigures.cgpa(data) == null ? _cgpa(semesters) : StudentFigures.format(StudentFigures.cgpa(data))),
        semesters: semesters,
        isLive: true,
        paused: data['archived'] == true && data['archiveKind'] == archiveKindInactive,
        mentorAssignedDate: mentor.isEmpty ? '—' : _text(data, 'mentorAssignedAt'),
        attention: StudentAttention.fromMap(data['attention']),
      );
    });
  }

  static String _text(Map<String, dynamic> data, String key) {
    final v = data[key];
    if (v == null) return '—';
    if (v is Timestamp) {
      final d = v.toDate();
      return '${d.day}/${d.month}/${d.year}';
    }
    final s = '$v'.trim();
    return s.isEmpty ? '—' : s;
  }

  static List<StudentSemesterRecord> _semesters(Map<String, dynamic> data) {
    final rows = (data['semesters'] as List?) ?? const [];
    return [
      for (final row in rows)
        if (row is Map)
          StudentSemesterRecord(
            semester: '${row['semesterName'] ?? 'Semester'}',
            academicSession: _text(data, 'session'),
            gpa: '${row['sgpa'] ?? '—'}'.trim().isEmpty ? '—' : '${row['sgpa']}',
            creditsCompleted: int.tryParse('${row['creditCompleted'] ?? ''}') ?? 0,
            academicStatus: _text(data, 'studentStatus'),
          ),
    ];
  }

  /// Credit-weighted average of semester GPAs, or "—" when there is none.
  static String _cgpa(List<StudentSemesterRecord> semesters) {
    double points = 0;
    int credits = 0;
    for (final s in semesters) {
      final gpa = double.tryParse(s.gpa);
      if (gpa == null || s.creditsCompleted <= 0) continue;
      points += gpa * s.creditsCompleted;
      credits += s.creditsCompleted;
    }
    return credits == 0 ? '—' : (points / credits).toStringAsFixed(2);
  }

  static StudentPortalProfile _profile(
    Map<String, dynamic> d,
    Map<String, dynamic> mentor,
    String? mentorId,
    String cgpa,
  ) {
    String m(String key) => _text(mentor, key);
    return StudentPortalProfile(
      studentId: _text(d, 'studentId'),
      fullName: _text(d, 'fullName'),
      email: _text(d, 'email'),
      phone: _text(d, 'contactNumber'),
      dateOfBirth: _text(d, 'dateOfBirth'),
      presentAddress: _text(d, 'presentAddress'),
      permanentAddress: _text(d, 'permanentAddress'),
      fatherName: _text(d, 'fatherName'),
      fatherContact: _text(d, 'fatherContact'),
      motherName: _text(d, 'motherName'),
      motherContact: _text(d, 'motherContact'),
      sscInstitution: _text(d, 'sscInstitution'),
      sscGpa: _text(d, 'sscGpa'),
      hscInstitution: _text(d, 'hscInstitution'),
      hscGpa: _text(d, 'hscGpa'),
      department: _text(d, 'department'),
      program: _text(d, 'program'),
      batch: _text(d, 'batch'),
      academicSession: _text(d, 'session'),
      semester: _text(d, 'currentSemester'),
      section: _text(d, 'section'),
      admissionDate: _text(d, 'admissionDate'),
      academicStatus: _text(d, 'studentStatus') == '—' ? 'Active' : _text(d, 'studentStatus'),
      cgpa: cgpa,
      assignedMentorName: mentor.isEmpty ? 'Unassigned' : m('fullName'),
      assignedMentorId: mentorId ?? '—',
      assignedMentorDesignation: mentor.isEmpty ? '—' : (m('designation') == '—' ? 'Teacher' : m('designation')),
      assignedMentorEmail: m('email'),
      assignedMentorPhone: m('phone'),
      assignedMentorOffice: m('department'),
      mentoringScore: (d['mentoringScore'] as num?)?.toDouble() ?? 100,
      guardianCode: (d['guardianCode'] as String?) ?? '',
    );
  }
}

/// Makes the signed-in student's [StudentPortalData] available to every
/// Student Portal page.
class StudentPortalScope extends InheritedWidget {
  final StudentPortalData data;

  const StudentPortalScope({super.key, required this.data, required super.child});

  static StudentPortalData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudentPortalScope>()?.data ?? StudentPortalData.demo;

  @override
  bool updateShouldNotify(StudentPortalScope oldWidget) => oldWidget.data != data;
}
