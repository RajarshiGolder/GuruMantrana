import '../models/student_portal_models.dart';

class StudentPortalDemoData {
  static const profile = StudentPortalProfile(
    studentId: 'STU-2024-001',
    fullName: 'Alex Vance',
    email: 'alex.vance@university.edu',
    phone: '+1 555-0147',
    department: 'Computer Science',
    program: 'B.Sc. Computer Science',
    batch: '2024-2028',
    academicSession: '2025-2026',
    semester: 'Semester 4',
    section: 'Section A',
    academicStatus: 'Active',
    cgpa: '3.85',
    assignedMentorName: 'Dr. Alan Turing',
    assignedMentorId: 'MTR-CS-101',
    assignedMentorDesignation: 'Associate Professor',
    assignedMentorEmail: 'alan.turing@university.edu',
    assignedMentorPhone: '+1 555-0101',
    assignedMentorOffice: 'Faculty Block B, Room 304',
  );

  static final List<StudentSemesterRecord> semesterRecords = [
    const StudentSemesterRecord(
      semester: 'Semester 1',
      academicSession: '2024-2025',
      gpa: '3.75',
      creditsCompleted: 16,
      academicStatus: 'Completed',
    ),
    const StudentSemesterRecord(
      semester: 'Semester 2',
      academicSession: '2024-2025',
      gpa: '3.80',
      creditsCompleted: 16,
      academicStatus: 'Completed',
    ),
    const StudentSemesterRecord(
      semester: 'Semester 3',
      academicSession: '2025-2026',
      gpa: '3.90',
      creditsCompleted: 16,
      academicStatus: 'Completed',
    ),
    const StudentSemesterRecord(
      semester: 'Semester 4',
      academicSession: '2025-2026',
      gpa: 'In Progress',
      creditsCompleted: 0,
      academicStatus: 'Current',
    ),
  ];

  static final List<StudentCourseResult> currentCourses = [
    const StudentCourseResult(
      courseCode: 'CS-401',
      courseName: 'Algorithms & Data Structures',
      credits: 4,
      grade: 'A',
      gradePoint: '4.00',
    ),
    const StudentCourseResult(
      courseCode: 'CS-402',
      courseName: 'Database Management Systems',
      credits: 4,
      grade: 'A-',
      gradePoint: '3.70',
    ),
    const StudentCourseResult(
      courseCode: 'CS-403',
      courseName: 'Software Engineering Principles',
      credits: 3,
      grade: 'A',
      gradePoint: '4.00',
    ),
    const StudentCourseResult(
      courseCode: 'MATH-401',
      courseName: 'Discrete Mathematics',
      credits: 3,
      grade: 'A',
      gradePoint: '4.00',
    ),
  ];

  static final List<StudentPortalMeeting> meetings = [
    StudentPortalMeeting(
      meetingId: 'MTG-098',
      title: 'Internship Recommendation Discussion',
      mentorName: 'Dr. Alan Turing',
      dateTime: DateTime.now().subtract(const Duration(days: 2)),
      duration: '30 mins',
      mode: 'Face-to-Face',
      locationOrLink: 'Faculty Block B, Room 304',
      agenda: 'Discuss tech internship applications for summer.',
      status: 'Completed',
      summary: 'Student provided resume draft. Approved for industry application. Send signed recommendation letter by Friday.',
    ),
    StudentPortalMeeting(
      meetingId: 'MTG-105',
      title: 'Semester 4 Mid-Term Progress Review',
      mentorName: 'Dr. Alan Turing',
      dateTime: DateTime.now().add(const Duration(days: 3, hours: 2)),
      duration: '30 mins',
      mode: 'Face-to-Face',
      locationOrLink: 'Faculty Block B, Room 304',
      agenda: 'Review current course performance and upcoming projects.',
      status: 'Scheduled',
    ),
    StudentPortalMeeting(
      meetingId: 'MTG-109',
      title: 'Electives & Major Specialization Advisory',
      mentorName: 'Dr. Alan Turing',
      dateTime: DateTime.now().add(const Duration(days: 10)),
      duration: '45 mins',
      mode: 'Online',
      locationOrLink: 'https://meet.university.edu/mentoring-109',
      agenda: 'Discuss course choices for AI/ML specialization next semester.',
      status: 'Scheduled',
    ),
  ];

  static final List<StudentCounsellingRequest> counsellingRequests = [
    StudentCounsellingRequest(
      requestId: 'REQ-301',
      subject: 'Guidance on Industry Internship Preparation',
      category: 'Career Guidance',
      message: 'I would like guidance on preparing for technical interviews and resume review for summer internships.',
      submissionDate: DateTime.now().subtract(const Duration(days: 5)),
      status: 'Approved',
      mentorResponse: 'Request approved. Meeting scheduled for internship recommendation discussion.',
    ),
    StudentCounsellingRequest(
      requestId: 'REQ-305',
      subject: 'Course Load Management Query',
      category: 'Academic Difficulty',
      message: 'Seeking guidance on balancing project deadlines with Database Systems coursework.',
      submissionDate: DateTime.now().subtract(const Duration(days: 1)),
      status: 'Pending',
    ),
  ];
}
