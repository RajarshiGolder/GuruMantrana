import '../../../../core/models/attention.dart';
import '../../../../core/models/inactivity.dart';
import '../../../../core/models/mentoring_score.dart';
import '../../../../core/models/student_figures.dart';

class StudentModel {
  final String studentId;
  final String fullName;
  final String department;
  final String program;
  final String batch;
  final String semester;
  final String academicStatus; // Active, Graduated, On Leave, Inactive
  final String performanceCategory; // Performing Well, Needs Monitoring, Requires Attention
  final String? email;
  final String? phone;
  final String? gpa;
  final String? attentionReason;

  /// Risk level (none / moderate / high / serious), see AttentionLevel.
  final String attentionLevel;

  /// Days without activity (null when not tracked) and its label.
  final int? inactiveDays;
  final String activity;

  /// The Firestore document ID, when loaded from Firestore.
  final String? docId;

  /// Mentoring score (starts at 100).
  final double mentoringScore;

  const StudentModel({
    required this.studentId,
    required this.fullName,
    required this.department,
    required this.program,
    required this.batch,
    required this.semester,
    required this.academicStatus,
    required this.performanceCategory,
    this.email,
    this.phone,
    this.gpa,
    this.attentionReason,
    this.attentionLevel = AttentionLevel.none,
    this.docId,
    this.inactiveDays,
    this.activity = Inactivity.notTracked,
    this.mentoringScore = ScoreRules.startScore,
    this.cgpa,
  });

  /// CGPA (entered or worked out from semester results), if known.
  final double? cgpa;

  /// Builds a student from a Firestore `students` record. Missing fields are
  /// shown as "—" rather than made-up values.
  factory StudentModel.fromFirestore(Map<String, dynamic> data, String docId) {
    String text(String key) {
      final v = data[key];
      return (v == null || '$v'.trim().isEmpty) ? '—' : '$v';
    }

    final status = text('studentStatus') == '—' ? 'Active' : text('studentStatus');
    final attention = StudentAttention.fromMap(data['attention']);
    final level = effectiveAttentionLevel(data);
    return StudentModel(
      studentId: text('studentId') == '—' ? docId : text('studentId'),
      fullName: text('fullName') == '—' ? 'Unnamed student' : text('fullName'),
      department: text('department'),
      program: text('program'),
      batch: text('batch'),
      semester: text('currentSemester'),
      academicStatus: status,
      performanceCategory: AttentionLevel.label(level),
      attentionLevel: level,
      inactiveDays: Inactivity.days(data),
      activity: Inactivity.label(data),
      attentionReason: attention.reasons.isNotEmpty
          ? attention.summary
          : (status == 'Requires Attention' ? 'Marked "Requires Attention" by staff.' : null),
      email: data['email'] as String?,
      phone: data['contactNumber'] as String?,
      docId: docId,
      mentoringScore: MentoringScore.of(data),
      cgpa: StudentFigures.cgpa(data),
    );
  }
}
