import '../models/student_portal_models.dart';

class StudentPortalDemoData {
  static const profile = StudentPortalProfile(
    studentId: '--',
    fullName: 'Student User',
    email: '--',
    phone: '--',
    dateOfBirth: '--',
    presentAddress: '--',
    permanentAddress: '--',
    fatherName: '--',
    fatherContact: '--',
    motherName: '--',
    motherContact: '--',
    sscInstitution: '--',
    sscGpa: '--',
    hscInstitution: '--',
    hscGpa: '--',
    department: '--',
    program: '--',
    batch: '--',
    academicSession: '--',
    semester: '--',
    section: '--',
    admissionDate: '--',
    academicStatus: '--',
    cgpa: '--',
    assignedMentorName: 'Unassigned',
    assignedMentorId: '--',
    assignedMentorDesignation: '--',
    assignedMentorEmail: '--',
    assignedMentorPhone: '--',
    assignedMentorOffice: '--',
  );

  static final List<StudentSemesterRecord> semesterRecords = [];
  static final List<StudentCourseResult> currentCourses = [];
}

