import 'attention.dart';

/// A teacher's mentees and their average mentoring score, from server-side
/// count / sum / average. The server's average only covers students with a
/// recorded score; the others are still at the starting 100.
class MenteeStats {
  final int mentees;
  final double? averageScore;
  const MenteeStats(this.mentees, this.averageScore);

  factory MenteeStats.fromAggregate(int count, double? sum, double? average) {
    if (count == 0) return const MenteeStats(0, null);
    // Students with a score = sum / average; the rest count as 100.
    final scored = (sum == null || average == null || average == 0) ? 0 : (sum / average).round();
    final total = (sum ?? 0) + 100.0 * (count - scored);
    return MenteeStats(count, total / count);
  }
}

/// Student numbers for dashboards, worked out from server-side counts
/// (each count costs about one read per 1,000 students) instead of
/// downloading every student.
///
/// The counts are combined so the result matches what the lists show:
/// archived students are left out, and a student marked "Requires
/// Attention" by staff counts as serious risk (see effectiveAttentionLevel).
class StudentCounts {
  final int total;
  final int assigned;
  final int serious;
  final int high;
  final int moderate;

  /// Students per status; students without a status count as Active.
  final Map<String, int> byStatus;

  const StudentCounts({
    required this.total,
    required this.assigned,
    required this.serious,
    required this.high,
    required this.moderate,
    required this.byStatus,
  });

  int get unassigned => total - assigned;

  /// Statuses counted one by one; "Active" is the rest.
  static const countedStatuses = ['On Leave', 'Graduated', 'Suspended', 'Requires Attention'];
  static const requiresAttention = 'Requires Attention';

  /// The raw counts needed, by name (each becomes one count query):
  /// `all`, `archived`, `assigned`, `archivedAssigned`, `ra`, and for each
  /// level L (serious / high / warning) `level:L`, `archivedLevel:L`,
  /// `raLevel:L`, and for each status S in [countedStatuses] `status:S`.
  static List<String> get rawKeys => [
        'all', 'archived', 'assigned', 'archivedAssigned', 'ra',
        for (final l in [AttentionLevel.serious, AttentionLevel.high, AttentionLevel.moderate]) ...['level:$l', 'archivedLevel:$l', 'raLevel:$l'],
        // "Requires Attention" is the same count as 'ra'.
        for (final s in countedStatuses)
          if (s != requiresAttention) 'status:$s',
      ];

  /// Combines the raw counts (missing ones count as 0).
  factory StudentCounts.fromRaw(Map<String, int> raw) {
    int r(String k) => raw[k] ?? 0;
    int level(String l) => r('level:$l') - r('archivedLevel:$l');
    final total = r('all') - r('archived');
    final byStatus = {for (final s in countedStatuses) s: r(s == requiresAttention ? 'ra' : 'status:$s')};
    byStatus['Active'] = total - byStatus.values.fold(0, (a, b) => a + b);
    return StudentCounts(
      total: total,
      assigned: r('assigned') - r('archivedAssigned'),
      // Marked "Requires Attention" counts as serious; it is never archived
      // (archived students have the status "Archived").
      serious: level(AttentionLevel.serious) + r('ra') - r('raLevel:${AttentionLevel.serious}'),
      high: level(AttentionLevel.high) - r('raLevel:${AttentionLevel.high}'),
      moderate: level(AttentionLevel.moderate) - r('raLevel:${AttentionLevel.moderate}'),
      byStatus: {for (final e in byStatus.entries) if (e.value > 0) e.key: e.value},
    );
  }
}
