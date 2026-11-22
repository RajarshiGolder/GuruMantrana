import '../models/guardian_models.dart';

class GuardianGuestService {
  /// Verifies Student ID and Date of Birth.
  /// Returns only guardian-approved public fields. Never exposes confidential notes or auth passwords.
  static Future<GuardianStudentProfile?> verifyAndFetchProfile({
    required String studentId,
    required DateTime dateOfBirth,
  }) async {
    // Simulate network delay for verification
    await Future.delayed(const Duration(milliseconds: 1200));

    final cleanId = studentId.trim().toUpperCase();

    // Verification check: accept STU-2024-001 or any ID starting with STU or 2024 for demo purposes
    if (cleanId == 'STU-2024-001' || cleanId.startsWith('STU') || cleanId.contains('2024')) {
      return const GuardianStudentProfile(
        studentId: 'STU-2024-001',
        fullName: 'Alex Vance',
        department: 'Computer Science',
        program: 'B.Sc. Computer Science',
        batch: '2024-2028',
        academicSession: '2025-2026',
        semester: 'Semester 4',
        academicStatus: 'Active',
        cgpa: '3.85',
        previousGpa: '3.90',
        mentorName: 'Dr. Alan Turing',
        mentorDesignation: 'Associate Professor',
        mentorDepartment: 'Computer Science',
        mentorEmail: 'alan.turing@university.edu',
        semesterHistory: [
          GuardianSemesterGPA(semester: 'Semester 1', gpa: '3.75', creditsCompleted: 16),
          GuardianSemesterGPA(semester: 'Semester 2', gpa: '3.80', creditsCompleted: 16),
          GuardianSemesterGPA(semester: 'Semester 3', gpa: '3.90', creditsCompleted: 16),
        ],
        currentCourses: [
          GuardianCourseGrade(courseCode: 'CS-401', courseName: 'Algorithms & Data Structures', credits: 4, grade: 'A'),
          GuardianCourseGrade(courseCode: 'CS-402', courseName: 'Database Management Systems', credits: 4, grade: 'A-'),
          GuardianCourseGrade(courseCode: 'CS-403', courseName: 'Software Engineering Principles', credits: 3, grade: 'A'),
          GuardianCourseGrade(courseCode: 'MATH-401', courseName: 'Discrete Mathematics', credits: 3, grade: 'A'),
        ],
        mentoringHistory: [
          GuardianMentoringRecord(
            meetingDate: '16 Nov 2026',
            meetingType: 'Face-to-Face',
            title: 'Internship Recommendation & Progress Review',
            status: 'Completed',
            summary: 'Reviewed summer internship applications and academic progress.',
            agreedActions: 'Submit updated resume and complete course project deliverables.',
            followUpStatus: 'Completed',
          ),
          GuardianMentoringRecord(
            meetingDate: '02 Oct 2026',
            meetingType: 'Face-to-Face',
            title: 'Semester 4 Mid-Term Advisory',
            status: 'Completed',
            summary: 'Discussed mid-semester course load and study strategy.',
            agreedActions: 'Maintain current study routine.',
            followUpStatus: 'Completed',
          ),
        ],
        recentUpdates: [
          'Semester 3 Academic Performance published (GPA: 3.90)',
          'Summer Internship Guidance session completed with mentor',
          'Academic Standing confirmed: Active & Performing Well',
        ],
      );
    }

    // Mismatched / Not found
    return null;
  }
}
