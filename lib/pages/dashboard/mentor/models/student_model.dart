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
  });
}
