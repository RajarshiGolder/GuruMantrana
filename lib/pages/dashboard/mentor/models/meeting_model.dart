class MeetingModel {
  final String meetingId;
  final String studentId;
  final String studentName;
  final String title;
  final DateTime dateTime;
  final String duration;
  final String mode; // 'Face-to-Face', 'Online'
  final String locationOrLink;
  final String agenda;
  final String status; // 'Upcoming', 'Completed', 'Cancelled'
  final String? summary;
  final String? followUpNotes;

  const MeetingModel({
    required this.meetingId,
    required this.studentId,
    required this.studentName,
    required this.title,
    required this.dateTime,
    required this.duration,
    required this.mode,
    required this.locationOrLink,
    required this.agenda,
    required this.status,
    this.summary,
    this.followUpNotes,
  });
}
