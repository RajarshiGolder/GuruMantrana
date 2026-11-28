import '../../../../core/models/attention.dart';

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

  /// Automatic attention level (none / warning / serious), see AttentionLevel.
  final String attentionLevel;

  /// The Firestore document ID, when loaded from Firestore.
  final String? docId;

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
  });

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
      attentionReason: attention.reasons.isNotEmpty
          ? attention.summary
          : (status == 'Requires Attention' ? 'Marked "Requires Attention" by staff.' : null),
      email: data['email'] as String?,
      phone: data['contactNumber'] as String?,
      docId: docId,
    );
  }
}
