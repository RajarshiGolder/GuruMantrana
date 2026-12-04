import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/section_models.dart';
import '../models/assessment_models.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'notification_service.dart';
import 'mentoring_score_service.dart';
import 'guardian_card_service.dart';
import 'inactivity_service.dart';
import 'attention_service.dart';
import '../data/live_query_cache.dart';

/// Course sections: a course taught by one teacher to enrolled students.
///
/// - Users with sections.create/edit/delete (academic admins, coordinators)
///   manage sections; department-scoped users only in their department,
///   with teachers and students from that department.
/// - Teachers see the sections they teach and their students.
/// - Students see the sections they are enrolled in.
class SectionService {
  static final SectionService _instance = SectionService._internal();
  factory SectionService() => _instance;
  SectionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const collection = 'sections';

  String get _universityId => AppSession().requireUniversityId;
  String get _me => AppSession().userId ?? '__no_user__';

  Query<Map<String, dynamic>> get _scoped =>
      _firestore.collection(collection).where('universityId', isEqualTo: _universityId);

  /// The department a department-scoped user is limited to, or null.
  String? get _scopeDepartment {
    final rbac = RbacService();
    if (!rbac.hasRole || rbac.currentRole.defaultDataScope != 'Department') return null;
    return AppSession().departmentId ?? '__no_department__';
  }

  void _require(String action) {
    if (!RbacService().can('sections', action)) {
      throw Exception('You do not have permission to $action course sections.');
    }
  }

  Future<Map<String, dynamic>> _owned(String coll, String id, String what) async {
    final data = (await _firestore.collection(coll).doc(id).get()).data();
    if (data == null || data['universityId'] != _universityId) throw Exception('$what not found in your university.');
    return data;
  }

  /// Validates and builds the stored fields for a section.
  Future<Map<String, dynamic>> _fields({
    required String courseDocId,
    required String sectionName,
    required String session,
    required String departmentId,
    required String teacherId,
    required List<String> studentDocIds,
  }) async {
    if (sectionName.trim().isEmpty) throw Exception('Enter a section name, e.g. "A".');
    final scope = _scopeDepartment;
    if (scope != null && departmentId != scope) throw Exception('You can only manage sections in your own department.');

    final course = await _owned('courses', courseDocId, 'Course');
    final dept = await _owned('departments', departmentId, 'Department');
    final teacher = await _owned('users', teacherId, 'Teacher');
    if (teacher['roleId'] != RbacService.mentorId) throw Exception('The selected person is not a teacher.');
    if (scope != null && teacher['departmentId'] != scope) throw Exception('Choose a teacher from your department.');

    for (final id in studentDocIds) {
      final student = await _owned('students', id, 'Student');
      if (scope != null && student['departmentId'] != scope) {
        throw Exception('${student['fullName']} is not in your department.');
      }
    }

    return {
      'universityId': _universityId,
      'courseDocId': courseDocId,
      'courseCode': course['id'] ?? '',
      'courseName': course['name'] ?? 'Course',
      'sectionName': sectionName.trim(),
      'session': session.trim(),
      'departmentId': departmentId,
      'departmentName': dept['name'],
      'teacherId': teacherId,
      'teacherName': teacher['fullName'],
      'studentDocIds': studentDocIds.toSet().toList(),
    };
  }

  Future<void> _checkUnique(String courseDocId, String sectionName, String session, {String? exceptId}) async {
    final clash = await _scoped
        .where('courseDocId', isEqualTo: courseDocId)
        .where('sectionName', isEqualTo: sectionName.trim())
        .get();
    if (clash.docs.any((d) => d.id != exceptId && (d.data()['session'] ?? '') == session.trim())) {
      throw Exception('Section "${sectionName.trim()}" of this course already exists for this session.');
    }
  }

  Future<void> createSection({
    required String courseDocId,
    required String sectionName,
    required String session,
    required String departmentId,
    required String teacherId,
    required List<String> studentDocIds,
  }) async {
    _require(RbacAction.create);
    await _checkUnique(courseDocId, sectionName, session);
    final data = await _fields(
      courseDocId: courseDocId,
      sectionName: sectionName,
      session: session,
      departmentId: departmentId,
      teacherId: teacherId,
      studentDocIds: studentDocIds,
    );
    await _firestore.collection(collection).add({...data, 'createdAt': FieldValue.serverTimestamp()});
    await NotificationService().send(
      recipientUserIds: [teacherId],
      title: 'New course section',
      message: 'You now teach ${data['courseCode']} ${data['courseName']} — Section ${data['sectionName']} (${studentDocIds.length} students).',
      type: NotificationType.section,
    );
    await AuditService().log(
      module: AuditModule.sections,
      action: 'Created course section',
      target: '${data['courseCode']} ${data['courseName']} — Section ${data['sectionName']}',
      details: 'Teacher: ${data['teacherName']}; ${studentDocIds.length} student(s)',
      departmentId: departmentId,
    );
  }

  Future<void> updateSection(
    String sectionId, {
    required String courseDocId,
    required String sectionName,
    required String session,
    required String departmentId,
    required String teacherId,
    required List<String> studentDocIds,
  }) async {
    _require(RbacAction.edit);
    final current = await _owned(collection, sectionId, 'Section');
    final scope = _scopeDepartment;
    if (scope != null && current['departmentId'] != scope) throw Exception('You can only manage sections in your own department.');
    await _checkUnique(courseDocId, sectionName, session, exceptId: sectionId);
    final data = await _fields(
      courseDocId: courseDocId,
      sectionName: sectionName,
      session: session,
      departmentId: departmentId,
      teacherId: teacherId,
      studentDocIds: studentDocIds,
    );
    await _firestore.collection(collection).doc(sectionId).update({...data, 'updatedAt': FieldValue.serverTimestamp()});
    if (current['teacherId'] != teacherId) {
      await NotificationService().send(
        recipientUserIds: [teacherId],
        title: 'New course section',
        message: 'You now teach ${data['courseCode']} ${data['courseName']} — Section ${data['sectionName']} (${studentDocIds.length} students).',
        type: NotificationType.section,
      );
    }
    await AuditService().log(
      module: AuditModule.sections,
      action: 'Updated course section',
      target: '${data['courseCode']} ${data['courseName']} — Section ${data['sectionName']}',
      details: 'Teacher: ${data['teacherName']}; ${studentDocIds.length} student(s)',
      departmentId: departmentId,
    );
  }

  Future<void> deleteSection(String sectionId) async {
    _require(RbacAction.delete);
    final current = await _owned(collection, sectionId, 'Section');
    final scope = _scopeDepartment;
    if (scope != null && current['departmentId'] != scope) throw Exception('You can only manage sections in your own department.');
    await _firestore.collection(collection).doc(sectionId).delete();
    await AuditService().log(
      module: AuditModule.sections,
      action: 'Deleted course section',
      target: '${current['courseCode']} ${current['courseName']} — Section ${current['sectionName']}',
      departmentId: current['departmentId'] as String?,
    );
  }

  /// The section's teacher saves results. [marks] maps student document IDs
  /// to marks out of 100 (null clears that student's result); only enrolled
  /// students can be graded.
  Future<void> saveGrades(String sectionId, Map<String, double?> marks, {Map<String, String> remarks = const {}}) async {
    final current = await _owned(collection, sectionId, 'Section');
    if (current['teacherId'] != _me) throw Exception('Only the section\'s teacher can enter grades.');
    final enrolled = Set<String>.from(current['studentDocIds'] ?? const []);

    final updates = <String, dynamic>{};
    var graded = 0;
    for (final entry in marks.entries) {
      if (!enrolled.contains(entry.key)) throw Exception('A student in the list is not enrolled in this section.');
      final value = entry.value;
      if (value == null) {
        updates['grades.${entry.key}'] = FieldValue.delete();
        continue;
      }
      final grade = StudentGrade.fromMarks(value, remarks: remarks[entry.key] ?? '');
      updates['grades.${entry.key}'] = {
        'marks': grade.marks,
        'letter': grade.letter,
        'point': grade.point,
        'remarks': grade.remarks,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      graded++;
    }
    if (updates.isEmpty) return;
    await _firestore.collection(collection).doc(sectionId).update(updates);
    // Published grades move each student's mentoring score.
    final courseTitle = '${current['courseCode'] ?? ''} ${current['courseName'] ?? ''}'.trim();
    for (final e in marks.entries) {
      await MentoringScoreService().syncGrade(e.key, _universityId, sectionId, courseTitle, e.value == null ? null : StudentGrade.fromMarks(e.value!).letter);
    }
    final gradedIds = [for (final e in marks.entries) if (e.value != null) e.key];
    await Future.wait([
      ...marks.keys.map(GuardianCardService().refresh),
      // Getting marks counts as activity.
      ...gradedIds.map(InactivityService().markActive),
      ...marks.keys.map(AttentionService().refresh),
    ]);
    final accounts = await Future.wait(gradedIds.map((id) async => (await _firestore.collection('students').doc(id).get()).data()?['accountUserId'] as String?));
    await NotificationService().send(
      recipientUserIds: accounts,
      title: 'New grade published',
      message: 'Your grade for ${current['courseCode']} ${current['courseName']} is now available.',
      type: NotificationType.grade,
    );
    await AuditService().log(
      module: AuditModule.sections,
      action: 'Entered grades',
      target: '${current['courseCode']} ${current['courseName']} — Section ${current['sectionName']}',
      details: '$graded student(s) graded',
      departmentId: current['departmentId'] as String?,
    );
  }

  /// The mark distribution of a section's course (empty if not set up).
  Future<MarkDistribution> distributionOf(CourseSection section) async {
    final course = (await _firestore.collection('courses').doc(section.courseDocId).get()).data();
    if (course == null || course['universityId'] != _universityId) return MarkDistribution.empty;
    return MarkDistribution.fromList(course['distribution']);
  }

  /// The section's teacher saves assessment marks: student document ID ->
  /// (assessment key -> item marks, null = not entered). Totals and grades
  /// are worked out from the course's mark distribution; a grade is
  /// published once all of a student's marks are in.
  Future<void> saveAssessmentMarks(String sectionId, Map<String, Map<String, List<double?>>> marks) async {
    final current = await _owned(collection, sectionId, 'Section');
    if (current['teacherId'] != _me) throw Exception('Only the section\'s teacher can enter marks.');
    final section = CourseSection.fromFirestore(await _firestore.collection(collection).doc(sectionId).get());
    final distribution = await distributionOf(section);
    if (distribution.isEmpty) {
      throw Exception('This course has no mark distribution yet. Ask the department coordinator to set it up.');
    }
    final enrolled = section.studentDocIds.toSet();
    final byKey = {for (final c in distribution.components) c.key: c};

    final updates = <String, dynamic>{};
    final newlyGraded = <String>[];
    final changed = <String>[];
    final letters = <String, String?>{};
    for (final entry in marks.entries) {
      if (!enrolled.contains(entry.key)) throw Exception('A student in the list is not enrolled in this section.');
      final clean = <String, List<double?>>{};
      for (final c in entry.value.entries) {
        final component = byKey[c.key];
        if (component == null) continue;
        final items = [for (var i = 0; i < component.items; i++) i < c.value.length ? c.value[i] : null];
        for (final v in items) {
          if (v != null && (v < 0 || v > component.itemOutOf)) {
            throw Exception('${component.name} marks must be between 0 and ${formatMarks(component.itemOutOf)}.');
          }
        }
        clean[c.key] = items;
      }
      // Only students whose marks changed are written and refreshed.
      if (_sameMarks(section.assessmentMarks[entry.key] ?? const {}, clean)) continue;
      changed.add(entry.key);
      updates['assessmentMarks.${entry.key}'] = clean;
      final grade = distribution.resultFor(clean).grade;
      letters[entry.key] = grade?.letter;
      if (grade == null) {
        updates['grades.${entry.key}'] = FieldValue.delete();
      } else {
        if (section.grades[entry.key]?.letter != grade.letter || section.grades[entry.key]?.marks != grade.marks) {
          newlyGraded.add(entry.key);
        }
        updates['grades.${entry.key}'] = {
          'marks': grade.marks,
          'letter': grade.letter,
          'point': grade.point,
          'remarks': '',
          'updatedAt': FieldValue.serverTimestamp(),
        };
      }
    }
    if (updates.isEmpty) {
      // Nothing changed, but still recheck attention (e.g. older marks).
      await Future.wait(marks.keys.map(AttentionService().refresh));
      return;
    }
    await _firestore.collection(collection).doc(sectionId).update(updates);
    for (final id in changed) {
      await MentoringScoreService().syncGrade(id, _universityId, sectionId, '${section.courseCode} ${section.courseName}'.trim(), letters[id]);
    }

    final accounts = await Future.wait(newlyGraded.map((id) async => (await _firestore.collection('students').doc(id).get()).data()?['accountUserId'] as String?));
    await NotificationService().send(
      recipientUserIds: accounts,
      title: 'New grade published',
      message: 'Your grade for ${section.courseCode} ${section.courseName} is now available.',
      type: NotificationType.grade,
    );
    await Future.wait([
      ...changed.map(GuardianCardService().refresh),
      // Getting marks counts as activity.
      ...changed.map(InactivityService().markActive),
      // Every student is rechecked (marks saved earlier, or a changed
      // distribution); alerts only fire when a level gets worse.
      ...marks.keys.map(AttentionService().refresh),
    ]);
    await AuditService().log(
      module: AuditModule.sections,
      action: 'Entered assessment marks',
      target: section.title,
      details: '${changed.length} student(s) updated; ${newlyGraded.length} final grade(s) published',
      departmentId: section.departmentId,
    );
  }

  static bool _sameMarks(Map<String, List<double?>> a, Map<String, List<double?>> b) {
    final keys = {...a.keys, ...b.keys};
    for (final k in keys) {
      final x = a[k] ?? const [];
      final y = b[k] ?? const [];
      final n = x.length > y.length ? x.length : y.length;
      for (var i = 0; i < n; i++) {
        if ((i < x.length ? x[i] : null) != (i < y.length ? y[i] : null)) return false;
      }
    }
    return true;
  }

  /// Sections a given student is enrolled in (e.g. for their mentor).
  Stream<List<CourseSection>> streamForStudent(String studentDocId) =>
      _scoped.where('studentDocIds', arrayContains: studentDocId).snapshots().map(_sorted);

  List<CourseSection> _sorted(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map(CourseSection.fromFirestore).toList()..sort((a, b) => a.title.compareTo(b.title));

  /// Sections the signed-in user manages (their department when scoped).
  Stream<List<CourseSection>> streamManaged() {
    final scope = _scopeDepartment;
    final query = scope == null ? _scoped : _scoped.where('departmentId', isEqualTo: scope);
    return _shared('managed|${scope ?? '*'}', () => query.snapshots()).map(_sorted);
  }

  /// Sections the signed-in teacher teaches.
  Stream<List<CourseSection>> streamTaught() =>
      _shared('taught|$_me', () => _scoped.where('teacherId', isEqualTo: _me).snapshots()).map(_sorted);

  /// Sections the signed-in student is enrolled in.
  Stream<List<CourseSection>> streamEnrolled() {
    final me = AppSession().studentDocId ?? '__no_student__';
    return _shared('enrolled|$me', () => _scoped.where('studentDocIds', arrayContains: me).snapshots()).map(_sorted);
  }

  /// One live query per session for each of these lists (see LiveQueryCache).
  Stream<QuerySnapshot<Map<String, dynamic>>> _shared(String what, Stream<QuerySnapshot<Map<String, dynamic>>> Function() open) =>
      LiveQueryCache().share('sections|${AppSession().universityId}|$what', open);

  /// The student records enrolled in [section], in name order.
  Future<List<Map<String, dynamic>>> studentsOf(CourseSection section) async {
    final snaps = await Future.wait(section.studentDocIds.map((id) => _firestore.collection('students').doc(id).get()));
    final students = [
      for (final s in snaps)
        if (s.data() != null && s.data()!['universityId'] == _universityId && s.data()!['archived'] != true) {...s.data()!, '_docId': s.id},
    ];
    students.sort((a, b) => '${a['fullName']}'.compareTo('${b['fullName']}'));
    return students;
  }

  /// True when the signed-in user teaches a section the student is in.
  Future<bool> teachesStudent(String studentDocId) async {
    final snap = await _scoped
        .where('teacherId', isEqualTo: _me)
        .where('studentDocIds', arrayContains: studentDocId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  /// True when any section uses the course (used before deleting a course).
  Future<bool> courseInUse(String courseDocId) async {
    final snap = await _scoped.where('courseDocId', isEqualTo: courseDocId).limit(1).get();
    return snap.docs.isNotEmpty;
  }
}
