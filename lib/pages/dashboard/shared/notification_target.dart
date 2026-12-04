// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import '../../../core/models/attention.dart';
import '../../../core/models/mentoring_models.dart';
import '../../../core/services/notification_service.dart';
import 'list_preset.dart';

/// A page (by its menu name) and the filters to open it with.
typedef PageTarget = (String page, Map<String, String> filters);

/// Where a notification's work is done. It is worked out from the title, so
/// notifications sent earlier are clickable too.
class NotificationTarget {
  // Menu names of the student portal.
  static const studentPages = ['Dashboard', 'Academic Progress', 'My Mentor', 'My Meetings', 'Counselling', 'Profile'];

  /// Opens the "Course Students" side of My Students.
  static const viewKey = '_view';
  static const courses = 'courses';

  static const _pending = {PresetKey.status: CounsellingStatus.pending};
  static const _unassigned = {PresetKey.mentor: PresetKey.unassigned};

  /// Possible pages, best first; each user only has some of them.
  static List<PageTarget> candidates(AppNotification n) {
    final t = n.title;
    bool has(String s) => t.toLowerCase().contains(s);

    if (t.startsWith('Maintenance request')) return const [('Maintenance Requests', {})];

    // Drop requests and inactive students.
    if (has('mentee drop request')) return const [('Drop Requests', {})];
    if (has('mentee drop')) return const [('My Students', {})];
    if (has('inactive student dropped')) return const [('Inactive Students', {})];

    // A mentor has to be assigned.
    if (has('needs a new mentor') || has('student has returned') || has('needs a mentor')) {
      return const [('Assign Students', {}), ('Student Management', _unassigned), ('User Management', _unassigned)];
    }

    // Risk zones.
    if (has('student in the serious')) {
      final risk = {PresetKey.risk: PresetKey.level(AttentionLevel.serious)};
      return [
        if (n.message.contains('No mentor is assigned')) ('Assign Students', const {}),
        if (n.message.contains('counselling request has been created')) ('Counselling Sessions', _pending),
        ('My Students', risk),
        ('Student Management', risk),
        ('User Management', risk),
      ];
    }
    if (t.startsWith('Mentee in the')) {
      for (final l in AttentionLevel.all) {
        if (has(AttentionLevel.categoryName(l).toLowerCase())) return [('My Students', {PresetKey.risk: PresetKey.level(l)})];
      }
      return const [('My Students', {PresetKey.risk: PresetKey.anyRisk})];
    }
    if (t.startsWith('You are in the') || t.startsWith('Your marks') || has('grade published')) {
      return const [('Academic Progress', {})];
    }

    // Mentors and mentees.
    if (has('new mentee')) {
      return has('counselling') ? const [('Counselling Sessions', _pending)] : const [('My Students', {})];
    }
    if (has('your mentor') || has('welcome back')) return const [('My Mentor', {})];

    switch (n.type) {
      case NotificationType.counselling:
        return has('declined')
            ? const [('Counselling', {}), ('Mentoring Activities', {}), ('Counselling Overview', {}), ('My Students', {})]
            : const [('Counselling Sessions', _pending), ('Counselling', {}), ('Mentoring Activities', {}), ('Counselling Overview', {})];
      case NotificationType.meeting:
        return const [('My Meetings', {}), ('Mentoring Activities', {}), ('Counselling Overview', {}), ('Schedule Meetings', {})];
      case NotificationType.section:
        return const [('My Students', {viewKey: courses}), ('Course Sections', {})];
      case NotificationType.grade:
        return const [('Academic Progress', {}), ('My Students', {})];
      case NotificationType.maintenance:
        return const [('Maintenance Requests', {})];
      case NotificationType.assignment:
        return const [('My Mentor', {}), ('My Students', {}), ('Student Management', {})];
    }
    return const [];
  }

  /// The page to open for this user; the dashboard when there is none.
  static PageTarget pick(AppNotification n, bool Function(String page) hasPage) =>
      candidates(n).where((c) => hasPage(c.$1)).firstOrNull ?? ('Dashboard', const {});

  static VoidCallback? action(AppNotification n) {
    final (page, filters) = pick(n, DashboardNav.has);
    return DashboardNav.tap([page], filters);
  }
}
