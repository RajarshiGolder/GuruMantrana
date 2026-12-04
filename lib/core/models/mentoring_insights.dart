import 'attention.dart';

/// One change of one assessment's risk level, from the score history.
class RiskEvent {
  final String studentDocId;

  /// The course assessment it is about (score history source key).
  final String key;
  final String level;
  final DateTime at;
  const RiskEvent(this.studentDocId, this.key, this.level, this.at);

  /// The level a score history reason names ("High risk: CSE-301 …");
  /// anything else (e.g. "No longer applies") means no risk.
  static String levelOf(String reason) {
    for (final l in AttentionLevel.all) {
      if (reason.startsWith('${AttentionLevel.categoryName(l)}:')) return l;
    }
    return AttentionLevel.none;
  }
}

/// What the charts need to know about a student.
class InsightStudent {
  final String id;
  final String? mentorId;
  final String? mentorName;
  final DateTime? createdAt;

  /// The level stored now and since when, so the last point is always right.
  final String level;
  final DateTime? levelSince;
  const InsightStudent(this.id, {this.mentorId, this.mentorName, this.createdAt, this.level = AttentionLevel.none, this.levelSince});
}

/// A mentor change of one student. [mentorId] is null when dropped.
class MentorChange {
  final String studentDocId;
  final String? mentorId;
  final String? previousMentorId;
  final DateTime at;
  const MentorChange(this.studentDocId, this.mentorId, this.previousMentorId, this.at);
}

enum InsightUnit { day, week, month, year }

/// A stretch of time: from [start] up to (not including) [end].
class Period {
  final DateTime start;
  final DateTime end;
  final String label;
  const Period(this.start, this.end, this.label);

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// The last days, weeks, months or years up to [now], oldest first.
  static List<Period> last(InsightUnit unit, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (unit) {
      case InsightUnit.day:
        return [
          for (var i = 29; i >= 0; i--)
            () {
              final d = DateTime(today.year, today.month, today.day - i);
              return Period(d, DateTime(d.year, d.month, d.day + 1), '${d.day} ${_months[d.month - 1]}');
            }(),
        ];
      case InsightUnit.week:
        final monday = DateTime(today.year, today.month, today.day - (today.weekday - 1));
        return [
          for (var i = 11; i >= 0; i--)
            () {
              final d = DateTime(monday.year, monday.month, monday.day - 7 * i);
              return Period(d, DateTime(d.year, d.month, d.day + 7), '${d.day} ${_months[d.month - 1]}');
            }(),
        ];
      case InsightUnit.month:
        return [
          for (var i = 11; i >= 0; i--)
            () {
              final d = DateTime(today.year, today.month - i);
              return Period(d, DateTime(d.year, d.month + 1), '${_months[d.month - 1]}${d.month == 1 ? ' ${d.year}' : ''}');
            }(),
        ];
      case InsightUnit.year:
        return [for (var i = 4; i >= 0; i--) Period(DateTime(today.year - i), DateTime(today.year - i + 1), '${today.year - i}')];
    }
  }

  /// The semester [back] semesters before the one [now] is in. Spring is
  /// January–April, Summer May–August, Fall September–December.
  static Period semester(DateTime now, [int back = 0]) {
    final index = now.year * 3 + (now.month - 1) ~/ 4 - back;
    final year = index ~/ 3, part = index % 3;
    return Period(DateTime(year, part * 4 + 1), DateTime(year, part * 4 + 5), '${const ['Spring', 'Summer', 'Fall'][part]} $year');
  }
}

/// Risk changes in one period.
class RiskBucket {
  final Period period;

  /// Students in each level at the end of the period.
  final Map<String, int> atEnd;
  final int gotWorse;
  final int gotBetter;
  const RiskBucket(this.period, this.atEnd, this.gotWorse, this.gotBetter);

  int get total => atEnd.values.fold(0, (a, b) => a + b);
}

/// How a mentor's mentees did between two dates.
class MentorOutcome {
  final String mentorId;
  final String name;
  int mentees = 0;

  /// Moved to a milder level.
  int better = 0;

  /// At risk at both dates, same level.
  int stuck = 0;

  /// Moved to a worse level.
  int worse = 0;

  /// Not at risk at either date.
  int fine = 0;
  int meetings = 0;
  MentorOutcome(this.mentorId, this.name);

  /// Mentees whose level tells something about the mentoring.
  int get judged => better + stuck + worse;

  /// Better minus worse and stuck: below 0 means more struggling than
  /// recovering mentees.
  int get net => better - worse - stuck;

  static const minJudged = 3;

  String get verdict => judged < minJudged
      ? 'Too few to judge'
      : net > 0
          ? 'Doing well'
          : net < 0
              ? 'Needs a look'
              : 'Mixed';
}

/// Risk levels over time, rebuilt from the score history.
class MentoringInsights {
  final Map<String, InsightStudent> students;
  final Map<String, List<(DateTime, String)>> _timeline;
  final Map<String, List<MentorChange>> _changes;

  /// When the recorded history begins (null: nothing recorded).
  final DateTime? historyStart;

  MentoringInsights._(this.students, this._timeline, this._changes, this.historyStart);

  factory MentoringInsights({required List<InsightStudent> students, required List<RiskEvent> events, List<MentorChange> changes = const []}) {
    final byId = {for (final s in students) s.id: s};
    final perStudent = <String, List<RiskEvent>>{};
    for (final e in events) {
      if (byId.containsKey(e.studentDocId)) (perStudent[e.studentDocId] ??= []).add(e);
    }
    final timeline = <String, List<(DateTime, String)>>{};
    for (final s in students) {
      final list = (perStudent[s.id] ?? [])..sort((a, b) => a.at.compareTo(b.at));
      final levels = <String, String>{};
      final line = <(DateTime, String)>[];
      var current = AttentionLevel.none;
      for (final e in list) {
        levels[e.key] = e.level;
        final overall = levels.values.fold(AttentionLevel.none, AttentionLevel.worst);
        if (overall != current) {
          line.add((e.at, overall));
          current = overall;
        }
      }
      // The stored level is the truth now, even if an entry is missing.
      if (current != s.level && s.levelSince != null) {
        line.add((line.isNotEmpty && s.levelSince!.isBefore(line.last.$1) ? line.last.$1 : s.levelSince!, s.level));
      }
      if (line.isNotEmpty) timeline[s.id] = line;
    }
    final firsts = [for (final l in timeline.values) l.first.$1]..sort();
    final perChange = <String, List<MentorChange>>{};
    for (final c in changes) {
      (perChange[c.studentDocId] ??= []).add(c);
    }
    for (final l in perChange.values) {
      l.sort((a, b) => a.at.compareTo(b.at));
    }
    return MentoringInsights._(byId, timeline, perChange, firsts.firstOrNull);
  }

  /// The student's level just before [t].
  String levelAt(String studentId, DateTime t) {
    var level = AttentionLevel.none;
    for (final (at, l) in _timeline[studentId] ?? const <(DateTime, String)>[]) {
      if (!at.isBefore(t)) break;
      level = l;
    }
    return level;
  }

  /// The student's mentor just before [t].
  String? mentorAt(String studentId, DateTime t) {
    final list = _changes[studentId];
    if (list == null || list.isEmpty) return students[studentId]?.mentorId;
    String? mentor = list.first.previousMentorId;
    for (final c in list) {
      if (!c.at.isBefore(t)) break;
      mentor = c.mentorId;
    }
    return mentor;
  }

  /// Students at risk at the end of each period, and how many got worse or
  /// better during it. Periods that have not started are left out.
  List<RiskBucket> trend(List<Period> periods, DateTime now) => [
        for (final p in periods)
          if (p.start.isBefore(now))
            () {
              final atEnd = {for (final l in AttentionLevel.all) l: 0};
              var worse = 0, better = 0;
              for (final entry in _timeline.entries) {
                final end = levelAt(entry.key, p.end);
                if (atEnd.containsKey(end)) atEnd[end] = atEnd[end]! + 1;
                final before = AttentionLevel.rank(levelAt(entry.key, p.start));
                final after = AttentionLevel.rank(end);
                if (after > before) worse++;
                if (after < before) better++;
              }
              return RiskBucket(p, atEnd, worse, better);
            }(),
      ];

  /// How many students went from each level (at the start) to each level
  /// (at the end): movement[from][to].
  Map<String, Map<String, int>> movement(Period p) {
    const levels = [AttentionLevel.none, ...AttentionLevel.all];
    final out = {for (final a in levels) a: {for (final b in levels) b: 0}};
    for (final s in students.values) {
      if (s.createdAt != null && !s.createdAt!.isBefore(p.end)) continue;
      final from = levelAt(s.id, p.start), to = levelAt(s.id, p.end);
      out[from]![to] = out[from]![to]! + 1;
    }
    return out;
  }

  /// Mentors with how their mentees moved in [p]. A student counts for the
  /// mentor they had for the whole period (or since they were added).
  List<MentorOutcome> mentorOutcomes(Period p, Map<String, String> mentorNames, {Map<String, int> meetings = const {}}) {
    final out = {for (final e in mentorNames.entries) e.key: MentorOutcome(e.key, e.value)..meetings = meetings[e.key] ?? 0};
    for (final s in students.values) {
      if (s.createdAt != null && !s.createdAt!.isBefore(p.end)) continue;
      final mentor = mentorAt(s.id, p.end);
      final o = out[mentor];
      if (o == null) continue;
      o.mentees++;
      // Taken over during the period: the result is not this mentor's alone.
      final atStart = mentorAt(s.id, p.start);
      if (atStart != null && atStart != mentor) continue;
      final from = AttentionLevel.rank(levelAt(s.id, p.start)), to = AttentionLevel.rank(levelAt(s.id, p.end));
      if (to < from) {
        o.better++;
      } else if (to > from) {
        o.worse++;
      } else if (to > 0) {
        o.stuck++;
      } else {
        o.fine++;
      }
    }
    return out.values.where((o) => o.mentees > 0).toList()
      ..sort((a, b) => a.net != b.net ? a.net.compareTo(b.net) : a.name.compareTo(b.name));
  }

  /// Students at risk now, by how many semesters in a row they ended at
  /// risk (the current one counts): index 0 = one semester.
  List<int> persistence(DateTime now, {int most = 4}) {
    final out = List.filled(most, 0);
    for (final id in _timeline.keys) {
      var streak = 0;
      while (streak < most) {
        final p = Period.semester(now, streak);
        final at = p.end.isBefore(now) ? p.end : now.add(const Duration(seconds: 1));
        if (levelAt(id, at) == AttentionLevel.none) break;
        streak++;
      }
      if (streak > 0) out[streak - 1]++;
    }
    return out;
  }
}
