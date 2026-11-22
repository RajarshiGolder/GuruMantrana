class CounsellingRequestModel {
  final String requestId;
  final String studentId;
  final String studentName;
  final String subject;
  final String message;
  final DateTime submissionDate;
  final String priority; // 'Low', 'Medium', 'High', 'Urgent'
  final String status; // 'Pending', 'Approved', 'Rejected', 'Completed'
  final String? mentorNotes;

  const CounsellingRequestModel({
    required this.requestId,
    required this.studentId,
    required this.studentName,
    required this.subject,
    required this.message,
    required this.submissionDate,
    required this.priority,
    required this.status,
    this.mentorNotes,
  });
}
