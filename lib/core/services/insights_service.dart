import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attention.dart';
import '../models/mentoring_insights.dart';
import '../models/mentoring_score.dart';
import '../session/app_session.dart';
import 'university_admin_service.dart';

/// Loads what the mentoring charts need, limited to the user's department
/// when scoped: the risk entries of the score history, the students, the
/// mentor changes and the teachers. Kept for 10 minutes.
class InsightsService {
  static final InsightsService _instance = InsightsService._internal();
  factory InsightsService() => _instance;
  InsightsService._internal();

  (String, DateTime, Future<(MentoringInsights, Map<String, String>)>)? _cache;

  Future<(MentoringInsights, Map<String, String>)> load({bool refresh = false}) {
    final admin = UniversityAdminService();
    final uni = AppSession().requireUniversityId;
    final dept = admin.scopeDepartmentId;
    final key = '$uni|$dept|${AppSession().userId}';
    final hit = _cache;
    if (!refresh && hit != null && hit.$1 == key && DateTime.now().difference(hit.$2) < const Duration(minutes: 10)) return hit.$3;
    final future = () async {
      var q = FirebaseFirestore.instance
          .collection('scoreEvents')
          .where('universityId', isEqualTo: uni)
          .where('category', isEqualTo: ScoreCategory.riskZone);
      if (dept != null) q = q.where('departmentId', isEqualTo: dept);
      final eventsFuture = q.get();
      final studentsFuture = admin.streamStudents().first;
      final changesFuture = admin.streamAssignmentHistory().first;
      final mentorsFuture = admin.streamMentors().first;
      DateTime? t(Object? v) => v is Timestamp ? v.toDate() : null;

      final events = [
        for (final d in (await eventsFuture).docs)
          if (t(d.data()['createdAt']) != null)
            RiskEvent('${d.data()['studentDocId']}', '${d.data()['sourceKey'] ?? d.id}', RiskEvent.levelOf('${d.data()['reason'] ?? ''}'), t(d.data()['createdAt'])!),
      ];
      final students = [
        for (final d in (await studentsFuture).docs)
          () {
            final m = d.data() as Map<String, dynamic>;
            final a = StudentAttention.fromMap(m['attention']);
            return InsightStudent(d.id,
                mentorId: m['assignedMentorId'] as String?, mentorName: m['assignedMentorName'] as String?, createdAt: t(m['createdAt']), level: a.level, levelSince: a.updatedAt);
          }(),
      ];
      final changes = [
        for (final d in (await changesFuture).docs)
          () {
            final m = d.data() as Map<String, dynamic>;
            String? id(Object? v) => v == null || '$v'.isEmpty ? null : '$v';
            return MentorChange('${m['studentDocId']}', id(m['mentorId']), id(m['previousMentorId']), t(m['createdAt']) ?? DateTime.now());
          }(),
      ];
      final mentors = {for (final d in (await mentorsFuture).docs) d.id: '${(d.data() as Map)['fullName'] ?? 'Teacher'}'};
      return (MentoringInsights(students: students, events: events, changes: changes), mentors);
    }();
    _cache = (key, DateTime.now(), future);
    // A failure is not kept.
    future.then((_) {}, onError: (_) => _cache = null);
    return future;
  }
}
