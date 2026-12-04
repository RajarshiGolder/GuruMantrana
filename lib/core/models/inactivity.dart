import 'package:cloud_firestore/cloud_firestore.dart';

/// How long a student has shown no activity. A student is active when they
/// sign in, complete a mentoring meeting, or get marks ("lastActiveAt").
/// Until the first of these, time counts from when the student was added.
class Inactivity {
  /// On the watch list from this many days.
  static const watchDays = 30;

  /// The mentor may ask to drop the student from this many days (2 months).
  static const dropDays = 60;
  static const longDays = 90;

  static const active = 'Active';
  static const quiet = 'Quiet 1+ month';
  static const inactive = 'Inactive 2+ months';
  static const longInactive = 'Inactive 3+ months';
  static const notTracked = 'Not tracked';

  /// Worst first.
  static const labels = [longInactive, inactive, quiet, active, notTracked];

  /// Choices that match more than one label (for filters).
  static bool isInactive(String label) => label == inactive || label == longInactive;
  static bool isWatched(String label) => label == quiet || isInactive(label);

  static const anyInactive = 'Any inactive (2+ months)';

  static DateTime? lastActive(Map<String, dynamic> student) {
    DateTime? t(Object? v) => v is Timestamp ? v.toDate() : (v is DateTime ? v : null);
    return t(student['lastActiveAt']) ?? t(student['createdAt']);
  }

  /// Students who have left or are on approved leave are not watched.
  static bool isTracked(Map<String, dynamic> student) =>
      student['archived'] != true && !const ['Graduated', 'On Leave', 'Suspended'].contains(student['studentStatus']);

  /// Whole days without activity, or null when not tracked or unknown.
  static int? days(Map<String, dynamic> student, {DateTime? now}) {
    if (!isTracked(student)) return null;
    final last = lastActive(student);
    if (last == null) return null;
    final d = (now ?? DateTime.now()).difference(last).inDays;
    return d < 0 ? 0 : d;
  }

  static String label(Map<String, dynamic> student, {DateTime? now}) {
    final d = days(student, now: now);
    if (d == null) return notTracked;
    if (d >= longDays) return longInactive;
    if (d >= dropDays) return inactive;
    if (d >= watchDays) return quiet;
    return active;
  }

  static bool canAskToDrop(Map<String, dynamic> student, {DateTime? now}) => (days(student, now: now) ?? 0) >= dropDays;
}

/// The mark on a student archived because they were inactive.
const archiveKindInactive = 'inactive';

/// A dropped student's application to the Proctor to continue their studies.
class ReactivationRequest {
  static const pending = 'Pending';
  static const approved = 'Approved';
  static const declined = 'Declined';

  final String id;
  final String studentDocId;
  final String studentName;
  final String studentId;
  final String departmentId;
  final String reason;
  final String status;
  final String? decisionNote;
  final String? decidedByName;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  const ReactivationRequest({
    required this.id,
    required this.studentDocId,
    required this.studentName,
    required this.studentId,
    required this.departmentId,
    required this.reason,
    required this.status,
    this.decisionNote,
    this.decidedByName,
    this.createdAt,
    this.decidedAt,
  });

  bool get isPending => status == pending;

  factory ReactivationRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    DateTime? t(Object? v) => v is Timestamp ? v.toDate() : null;
    return ReactivationRequest(
      id: doc.id,
      studentDocId: '${d['studentDocId'] ?? ''}',
      studentName: '${d['studentName'] ?? ''}',
      studentId: '${d['studentId'] ?? ''}',
      departmentId: '${d['departmentId'] ?? ''}',
      reason: '${d['reason'] ?? ''}',
      status: '${d['status'] ?? pending}',
      decisionNote: d['decisionNote'] as String?,
      decidedByName: d['decidedByName'] as String?,
      createdAt: t(d['createdAt']),
      decidedAt: t(d['decidedAt']),
    );
  }
}
