class StudentPortalProfile {
  final String studentId;
  final String fullName;
  final String email;
  final String phone;
  final String department;
  final String program;
  final String batch;
  final String academicSession;
  final String semester;
  final String section;
  final String academicStatus;
  final String cgpa;
  final String assignedMentorName;
  final String assignedMentorId;
  final String assignedMentorDesignation;
  final String assignedMentorEmail;
  final String assignedMentorPhone;
  final String assignedMentorOffice;

  const StudentPortalProfile({
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.department,
    required this.program,
    required this.batch,
    required this.academicSession,
    required this.semester,
    required this.section,
    required this.academicStatus,
    required this.cgpa,
    required this.assignedMentorName,
    required this.assignedMentorId,
    required this.assignedMentorDesignation,
    required this.assignedMentorEmail,
    required this.assignedMentorPhone,
    required this.assignedMentorOffice,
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

class StudentPortalMeeting {
  final String meetingId;
  final String title;
  final String mentorName;
  final DateTime dateTime;
  final String duration;
  final String mode; // 'Face-to-Face', 'Online'
  final String locationOrLink;
  final String agenda;
  final String status; // 'Scheduled', 'Completed', 'Cancelled'
  final String? summary;

  const StudentPortalMeeting({
    required this.meetingId,
    required this.title,
    required this.mentorName,
    required this.dateTime,
    required this.duration,
    required this.mode,
    required this.locationOrLink,
    required this.agenda,
    required this.status,
    this.summary,
  });
}

class StudentCounsellingRequest {
  final String requestId;
  final String subject;
  final String category;
  final String message;
  final DateTime submissionDate;
  final String status; // 'Pending', 'Approved', 'Rejected', 'Completed'
  final String? mentorResponse;

  const StudentCounsellingRequest({
    required this.requestId,
    required this.subject,
    required this.category,
    required this.message,
    required this.submissionDate,
    required this.status,
    this.mentorResponse,
  });
}
