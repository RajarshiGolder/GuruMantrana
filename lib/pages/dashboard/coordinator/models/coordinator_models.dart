class CoordinatorMentorModel {
  final String mentorId;
  final String fullName;
  final String designation;
  final String department;
  final String email;
  final String phone;
  final int assignedStudentCount;
  final int maxCapacity;
  final String availability; // 'Available', 'Limited Availability', 'Unavailable'
  final String employmentStatus; // 'Active', 'On Leave', 'Inactive'

  const CoordinatorMentorModel({
    required this.mentorId,
    required this.fullName,
    required this.designation,
    required this.department,
    required this.email,
    required this.phone,
    required this.assignedStudentCount,
    required this.maxCapacity,
    required this.availability,
    required this.employmentStatus,
  });
}

class CoordinatorStudentModel {
  final String studentId;
  final String fullName;
  final String program;
  final String batch;
  final String academicSession;
  final String semester;
  final String? assignedMentorName;
  final String? assignedMentorId;
  final String academicStatus; // 'Active', 'Graduated', 'On Leave', 'Inactive'
  final String performanceStatus; // 'Performing Well', 'Needs Monitoring', 'Requires Attention'
  final String? email;
  final String? phone;

  const CoordinatorStudentModel({
    required this.studentId,
    required this.fullName,
    required this.program,
    required this.batch,
    required this.academicSession,
    required this.semester,
    this.assignedMentorName,
    this.assignedMentorId,
    required this.academicStatus,
    required this.performanceStatus,
    this.email,
    this.phone,
  });
}

class AssignmentHistoryModel {
  final String studentId;
  final String studentName;
  final String previousMentor;
  final String newMentor;
  final DateTime assignmentDate;
  final String reason;
  final String coordinatorName;

  const AssignmentHistoryModel({
    required this.studentId,
    required this.studentName,
    required this.previousMentor,
    required this.newMentor,
    required this.assignmentDate,
    required this.reason,
    required this.coordinatorName,
  });
}
