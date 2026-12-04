import 'package:cloud_firestore/cloud_firestore.dart';
import 'attention.dart';
import 'inactivity.dart';

/// A mentor's request to stop mentoring a mentee who is in the serious risk
/// zone. The Department Head approves or declines it; once approved the
/// student has no mentor until the department assigns a new one.
class DropoutStatus {
  static const pending = 'Pending';
  static const approved = 'Approved';
  static const declined = 'Declined';
}

/// Why the mentor asks: the serious risk zone, or no activity for 2+ months.
class DropoutKind {
  static const risk = 'risk';
  static const inactive = 'inactive';
  static String label(String k) => k == inactive ? 'Inactive student' : 'Serious risk';
}

class DropoutRequest {
  final String id;
  final String kind;
  final String studentDocId;
  final String studentName;
  final String studentId;
  final String departmentId;
  final String mentorId;
  final String mentorName;
  final String reason;
  final String zoneSummary;
  final String status;
  final String? decidedByName;
  final String? decisionNote;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  const DropoutRequest({
    required this.id,
    this.kind = DropoutKind.risk,
    required this.studentDocId,
    required this.studentName,
    required this.studentId,
    required this.departmentId,
    required this.mentorId,
    required this.mentorName,
    required this.reason,
    required this.zoneSummary,
    required this.status,
    this.decidedByName,
    this.decisionNote,
    this.createdAt,
    this.decidedAt,
  });

  bool get isInactive => kind == DropoutKind.inactive;
  bool get isPending => status == DropoutStatus.pending;

  factory DropoutRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    DateTime? time(Object? v) => v is Timestamp ? v.toDate() : null;
    return DropoutRequest(
      id: doc.id,
      kind: '${d['kind'] ?? DropoutKind.risk}',
      studentDocId: '${d['studentDocId'] ?? ''}',
      studentName: '${d['studentName'] ?? ''}',
      studentId: '${d['studentId'] ?? ''}',
      departmentId: '${d['departmentId'] ?? ''}',
      mentorId: '${d['mentorId'] ?? ''}',
      mentorName: '${d['mentorName'] ?? ''}',
      reason: '${d['reason'] ?? ''}',
      zoneSummary: '${d['zoneSummary'] ?? ''}',
      status: '${d['status'] ?? DropoutStatus.pending}',
      decidedByName: d['decidedByName'] as String?,
      decisionNote: d['decisionNote'] as String?,
      createdAt: time(d['createdAt']),
      decidedAt: time(d['decidedAt']),
    );
  }

  /// Why [mentorUserId] may not ask to drop this student, or null if they
  /// may: they must be the student's mentor, the student must be in the
  /// serious risk zone, a reason is needed, and only one request may be open.
  static String? problem({
    required Map<String, dynamic> student,
    required String? mentorUserId,
    required bool hasPendingRequest,
    String reason = 'x',
    String kind = DropoutKind.risk,
    DateTime? now,
  }) {
    if (mentorUserId == null || mentorUserId.isEmpty || student['assignedMentorId'] != mentorUserId) {
      return 'Only the student\'s mentor can ask to drop them.';
    }
    if (kind == DropoutKind.inactive) {
      if (!Inactivity.canAskToDrop(student, now: now)) {
        return 'A mentee can be dropped as inactive only after ${Inactivity.dropDays} days without activity.';
      }
    } else if (StudentAttention.fromMap(student['attention']).level != AttentionLevel.serious) {
      return 'A mentee can only be dropped while in the serious risk zone.';
    }
    if (hasPendingRequest) return 'A drop request for this student is already waiting for the Department Head.';
    if (reason.trim().length < 10) return 'Explain why (at least 10 characters).';
    return null;
  }
}
