import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/attention.dart';
import 'package:mantrana/core/services/notification_service.dart';
import 'package:mantrana/pages/dashboard/shared/list_preset.dart';
import 'package:mantrana/pages/dashboard/shared/notification_target.dart';

const _mentor = {'Dashboard', 'My Students', 'Schedule Meetings', 'Counselling Sessions', 'Meeting History', 'Maintenance Requests'};
const _coord = {'Dashboard', 'Course Sections', 'Teachers', 'Student Management', 'Assign Students', 'Mentoring Activities', 'Drop Requests', 'Inactive Students', 'Maintenance Requests'};
const _head = {'Dashboard', 'Student Management', 'Counselling Overview', 'Mentoring Activities', 'Drop Requests', 'Inactive Students'};
final _student = NotificationTarget.studentPages.toSet();

(String, Map<String, String>) go(Set<String> pages, String title, String type, [String message = '']) =>
    NotificationTarget.pick(AppNotification(id: '1', title: title, message: message, type: type, isUnread: true, createdAt: DateTime(2026)), pages.contains);

void main() {
  const c = NotificationType.counselling, m = NotificationType.meeting, a = NotificationType.assignment, g = NotificationType.grade;

  test('teachers', () {
    expect(go(_mentor, 'New counselling request', c).$1, 'Counselling Sessions');
    expect(go(_mentor, 'New counselling request', c).$2, {'Status': 'Pending'});
    expect(go(_mentor, 'Counselling request for your new mentee', c).$1, 'Counselling Sessions');
    expect(go(_mentor, 'Student in the serious risk zone', c, 'X. A counselling request has been created.').$1, 'Counselling Sessions');
    expect(go(_mentor, 'Student in the serious risk zone', c, 'X').$1, 'My Students');
    final high = 'Mentee in the ${AttentionLevel.categoryName(AttentionLevel.high).toLowerCase()} zone';
    expect(go(_mentor, high, g).$2, {PresetKey.risk: PresetKey.level(AttentionLevel.high)});
    expect(go(_mentor, 'New mentees assigned', a).$1, 'My Students');
    expect(go(_mentor, 'Mentee drop declined', a).$1, 'My Students');
    expect(go(_mentor, 'New course section', NotificationType.section).$2, {NotificationTarget.viewKey: NotificationTarget.courses});
    expect(go(_mentor, 'Maintenance request: Done', NotificationType.maintenance).$1, 'Maintenance Requests');
  });

  test('coordinator and Department Head', () {
    expect(go(_coord, 'Student needs a new mentor', a).$1, 'Assign Students');
    expect(go(_coord, 'Counselling request needs a mentor', c).$1, 'Assign Students');
    expect(go(_coord, 'Student in the serious risk zone', c, 'X. No mentor is assigned.').$1, 'Assign Students');
    expect(go(_coord, 'Student in the serious risk zone', c, 'X').$1, 'Student Management');
    expect(go(_coord, 'Mentee drop request needs a Department Head', a).$1, 'Drop Requests');
    expect(go(_head, 'Mentee drop request', a).$1, 'Drop Requests');
    expect(go(_head, 'Student has returned', a).$1, 'Student Management');
    expect(go(_head, 'Student has returned', a).$2, {PresetKey.mentor: PresetKey.unassigned});
    expect(go(_head, 'Inactive student dropped', a).$1, 'Inactive Students');
    expect(go(_head, 'Meeting scheduled', m).$1, 'Mentoring Activities');
  });

  test('students', () {
    expect(go(_student, 'New grade published', g).$1, 'Academic Progress');
    expect(go(_student, 'Your marks are in the serious risk zone', g).$1, 'Academic Progress');
    expect(go(_student, 'Your mentor has been assigned', a).$1, 'My Mentor');
    expect(go(_student, 'Your mentor is changing', a).$1, 'My Mentor');
    for (final t in ['Meeting scheduled', 'Meeting cancelled', 'Meeting notes added']) {
      expect(go(_student, t, m).$1, 'My Meetings');
    }
    expect(go(_student, 'Counselling request declined', c).$1, 'Counselling');
  });

  test('anything unknown opens the dashboard', () {
    expect(go(_mentor, 'Hello', 'general').$1, 'Dashboard');
  });
}
