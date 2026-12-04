import 'package:cloud_firestore/cloud_firestore.dart';

/// Status values for counselling requests.
class CounsellingStatus {
  static const pending = 'Pending';
  static const accepted = 'Accepted';
  static const declined = 'Declined';
  static const completed = 'Completed';
}

/// Status values for meetings.
class MeetingStatus {
  static const scheduled = 'Scheduled';
  static const completed = 'Completed';
  static const cancelled = 'Cancelled';
}

/// A request for counselling sent to a student's mentor, by the student, a
/// coordinator, or another teacher.
class CounsellingRequest {
  final String id;
  final String studentDocId;
  final String studentName;
  final String studentId;
  final String? departmentId;
  final String mentorId;
  final String mentorName;
  final String requestedByName;
  final String requestedByRole;
  final String subject;
  final String category;
  final String message;
  final String status;
  final String? mentorResponse;
  final String? meetingId;
  final DateTime createdAt;

  const CounsellingRequest({
    required this.id,
    required this.studentDocId,
    required this.studentName,
    required this.studentId,
    required this.departmentId,
    required this.mentorId,
    required this.mentorName,
    required this.requestedByName,
    required this.requestedByRole,
    required this.subject,
    required this.category,
    required this.message,
    required this.status,
    required this.mentorResponse,
    required this.meetingId,
    required this.createdAt,
  });

  bool get isPending => status == CounsellingStatus.pending;

  factory CounsellingRequest.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return CounsellingRequest(
      id: doc.id,
      studentDocId: (d['studentDocId'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? 'Student',
      studentId: (d['studentId'] as String?) ?? '',
      departmentId: d['departmentId'] as String?,
      mentorId: (d['mentorId'] as String?) ?? '',
      mentorName: ((d['mentorName'] as String?) ?? '').isEmpty ? 'Not assigned yet' : d['mentorName'] as String,
      requestedByName: (d['requestedByName'] as String?) ?? '',
      requestedByRole: (d['requestedByRole'] as String?) ?? '',
      subject: (d['subject'] as String?) ?? '',
      category: (d['category'] as String?) ?? '',
      message: (d['message'] as String?) ?? '',
      status: (d['status'] as String?) ?? CounsellingStatus.pending,
      mentorResponse: d['mentorResponse'] as String?,
      meetingId: d['meetingId'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// A mentoring meeting between a mentor and one student.
class MentoringMeeting {
  final String id;
  final String studentDocId;
  final String studentName;
  final String studentId;
  final String? departmentId;
  final String mentorId;
  final String mentorName;
  final String title;
  final String agenda;
  final String mode;
  final String location;
  final DateTime dateTime;
  final int durationMinutes;
  final String status;
  final String? notes;
  final String? agreedActions;
  final String? counsellingRequestId;

  const MentoringMeeting({
    required this.id,
    required this.studentDocId,
    required this.studentName,
    required this.studentId,
    required this.departmentId,
    required this.mentorId,
    required this.mentorName,
    required this.title,
    required this.agenda,
    required this.mode,
    required this.location,
    required this.dateTime,
    required this.durationMinutes,
    required this.status,
    required this.notes,
    required this.agreedActions,
    required this.counsellingRequestId,
  });

  bool get isUpcoming => status == MeetingStatus.scheduled;

  factory MentoringMeeting.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MentoringMeeting(
      id: doc.id,
      studentDocId: (d['studentDocId'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? 'Student',
      studentId: (d['studentId'] as String?) ?? '',
      departmentId: d['departmentId'] as String?,
      mentorId: (d['mentorId'] as String?) ?? '',
      mentorName: (d['mentorName'] as String?) ?? 'Mentor',
      title: (d['title'] as String?) ?? 'Mentoring meeting',
      agenda: (d['agenda'] as String?) ?? '',
      mode: (d['mode'] as String?) ?? 'Face-to-Face',
      location: (d['location'] as String?) ?? '',
      dateTime: (d['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      durationMinutes: (d['durationMinutes'] as num?)?.toInt() ?? 30,
      status: (d['status'] as String?) ?? MeetingStatus.scheduled,
      notes: d['notes'] as String?,
      agreedActions: d['agreedActions'] as String?,
      counsellingRequestId: d['counsellingRequestId'] as String?,
    );
  }
}
