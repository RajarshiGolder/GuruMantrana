class StudentPortalProfile {
  final String studentId;
  final String fullName;
  final String email;
  final String phone;
  final String dateOfBirth;
  final String presentAddress;
  final String permanentAddress;

  final String fatherName;
  final String fatherContact;
  final String motherName;
  final String motherContact;

  final String sscInstitution;
  final String sscGpa;
  final String hscInstitution;
  final String hscGpa;

  final String department;
  final String program;
  final String batch;
  final String academicSession;
  final String semester;
  final String section;
  final String admissionDate;
  final String academicStatus;
  final String cgpa;
  
  final String assignedMentorName;
  final String assignedMentorId;
  final String assignedMentorDesignation;
  final String assignedMentorEmail;
  final String assignedMentorPhone;
  final String assignedMentorOffice;

  /// Mentoring score (starts at 100).
  final double mentoringScore;

  /// The code the student's guardians use with the Student ID in the
  /// guardian portal (empty until the university creates one).
  final String guardianCode;

  const StudentPortalProfile({
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.dateOfBirth,
    required this.presentAddress,
    required this.permanentAddress,
    required this.fatherName,
    required this.fatherContact,
    required this.motherName,
    required this.motherContact,
    required this.sscInstitution,
    required this.sscGpa,
    required this.hscInstitution,
    required this.hscGpa,
    required this.department,
    required this.program,
    required this.batch,
    required this.academicSession,
    required this.semester,
    required this.section,
    required this.admissionDate,
    required this.academicStatus,
    required this.cgpa,
    required this.assignedMentorName,
    required this.assignedMentorId,
    required this.assignedMentorDesignation,
    required this.assignedMentorEmail,
    required this.assignedMentorPhone,
    required this.assignedMentorOffice,
    this.mentoringScore = 100,
    this.guardianCode = '',
  });
}

class StudentSemesterRecord {
  final String semester;
  final String academicSession;
  final String gpa;
  final int creditsCompleted;
  final String academicStatus;

  const StudentSemesterRecord({
    required this.semester,
    required this.academicSession,
    required this.gpa,
    required this.creditsCompleted,
    required this.academicStatus,
  });
}

class StudentCourseResult {
  final String courseCode;
  final String courseName;
  final int credits;
  final String grade;
  final String gradePoint;

  const StudentCourseResult({
    required this.courseCode,
    required this.courseName,
    required this.credits,
    required this.grade,
    required this.gradePoint,
  });
}
