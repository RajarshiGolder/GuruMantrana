class CourseTeacherComplaint {
  final String id;
  final String studentId;
  final String studentName;
  final String courseCode;
  final String courseName;
  final String teacherName;
  final String issueCategory; // 'Low Attendance', 'Low Marks', 'Behavioral Concern', 'Other'
  final String description;
  final DateTime timestamp;
  final String status; // 'Pending Review', 'Counselling Scheduled', 'Resolved'

  CourseTeacherComplaint({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.courseCode,
    required this.courseName,
    required this.teacherName,
    required this.issueCategory,
    required this.description,
    required this.timestamp,
    this.status = 'Pending Review',
  });
}

class UniversityDataService {
  static final UniversityDataService _instance = UniversityDataService._internal();
  factory UniversityDataService() => _instance;
  UniversityDataService._internal();

  // Dynamic University Schemas created by Admin Panel
  final List<String> _departments = [];

  final List<String> _academicPrograms = [];

  final List<CourseTeacherComplaint> _teacherComplaints = [];

  List<String> getDepartments() => List.unmodifiable(_departments);
  List<String> getAcademicPrograms() => List.unmodifiable(_academicPrograms);
  List<CourseTeacherComplaint> getTeacherComplaints() => _teacherComplaints;

  void addDepartment(String deptName) {
    if (deptName.isNotEmpty && !_departments.contains(deptName)) {
      _departments.add(deptName);
    }
  }

  void addAcademicProgram(String programName) {
    if (programName.isNotEmpty && !_academicPrograms.contains(programName)) {
      _academicPrograms.add(programName);
    }
  }

  void submitTeacherComplaint(CourseTeacherComplaint complaint) {
    _teacherComplaints.insert(0, complaint);
  }
}
