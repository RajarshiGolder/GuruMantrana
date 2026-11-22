class GuardianStudentProfile {
  final String studentId;
  final String fullName;
  final String department;
  final String program;
  final String batch;
  final String academicSession;
  final String semester;
  final String academicStatus;
  final String cgpa;
  final String previousGpa;
  final String mentorName;
  final String mentorDesignation;
  final String mentorDepartment;
  final String mentorEmail;
  final List<GuardianSemesterGPA> semesterHistory;
  final List<GuardianCourseGrade> currentCourses;
  final List<GuardianMentoringRecord> mentoringHistory;
  final List<String> recentUpdates;

  const GuardianStudentProfile({
    required this.studentId,
    required this.fullName,
    required this.department,
    required this.program,
    required this.batch,
    required this.academicSession,
    required this.semester,
    required this.academicStatus,
    required this.cgpa,
    required this.previousGpa,
    required this.mentorName,
    required this.mentorDesignation,
    required this.mentorDepartment,
    required this.mentorEmail,
    required this.semesterHistory,
    required this.currentCourses,
    required this.mentoringHistory,
    required this.recentUpdates,
  });
}

class GuardianSemesterGPA {
  final String semester;
  final String gpa;
  final int creditsCompleted;

  const GuardianSemesterGPA({
    required this.semester,
    required this.gpa,
    required this.creditsCompleted,
  });
}

class GuardianCourseGrade {
  final String courseCode;
  final String courseName;
  final int credits;
  final String grade;

  const GuardianCourseGrade({
    required this.courseCode,
    required this.courseName,
    required this.credits,
    required this.grade,
  });
}

class GuardianMentoringRecord {
  final String meetingDate;
  final String meetingType; // 'Face-to-Face', 'Online'
  final String title;
  final String status;
  final String summary;
  final String agreedActions;
  final String followUpStatus;

  const GuardianMentoringRecord({
    required this.meetingDate,
    required this.meetingType,
    required this.title,
    required this.status,
    required this.summary,
    required this.agreedActions,
    required this.followUpStatus,
  });
}
