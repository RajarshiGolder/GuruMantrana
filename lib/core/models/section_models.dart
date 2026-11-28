import 'package:cloud_firestore/cloud_firestore.dart';
import 'grading.dart';
import 'assessment_models.dart';
export 'grading.dart';

/// A course section: one course, taught by one teacher, to a list of
/// enrolled students, in a given session.
class CourseSection {
  final String id;
  final String courseDocId;
  final String courseCode;
  final String courseName;
  final String sectionName;
  final String session;
  final String? departmentId;
  final String departmentName;
  final String teacherId;
  final String teacherName;
  final List<String> studentDocIds;

  /// Results entered by the teacher, keyed by student document ID.
  final Map<String, StudentGrade> grades;

  /// Assessment marks entered by the teacher: student document ID ->
  /// (assessment key -> item marks).
  final Map<String, Map<String, List<double?>>> assessmentMarks;

  const CourseSection({
    this.grades = const {},
    this.assessmentMarks = const {},
    required this.id,
    required this.courseDocId,
    required this.courseCode,
    required this.courseName,
    required this.sectionName,
    required this.session,
    required this.departmentId,
    required this.departmentName,
    required this.teacherId,
    required this.teacherName,
    required this.studentDocIds,
  });

  /// e.g. "CSE-201 Data Structures — Section A".
  String get title => '${courseCode.isEmpty ? '' : '$courseCode '}$courseName — Section $sectionName';

  factory CourseSection.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return CourseSection(
      id: doc.id,
      courseDocId: (d['courseDocId'] as String?) ?? '',
      courseCode: (d['courseCode'] as String?) ?? '',
      courseName: (d['courseName'] as String?) ?? 'Course',
      sectionName: (d['sectionName'] as String?) ?? '',
      session: (d['session'] as String?) ?? '',
      departmentId: d['departmentId'] as String?,
      departmentName: (d['departmentName'] as String?) ?? '',
      teacherId: (d['teacherId'] as String?) ?? '',
      teacherName: (d['teacherName'] as String?) ?? 'Teacher',
      studentDocIds: List<String>.from(d['studentDocIds'] ?? const []),
      grades: {
        for (final e in ((d['grades'] as Map?) ?? const {}).entries)
          if (e.value is Map) '${e.key}': StudentGrade.fromMap(Map<String, dynamic>.from(e.value as Map)),
      },
      assessmentMarks: {
        for (final e in ((d['assessmentMarks'] as Map?) ?? const {}).entries) '${e.key}': marksFromMap(e.value),
      },
    );
  }
}
