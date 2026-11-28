import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/assessment_models.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'section_service.dart';
import 'university_admin_service.dart';

/// Assessment types and course mark distributions.
///
/// - Department coordinators manage their own department's assessment types
///   and courses; admins with academic or assessment permissions manage any
///   department.
/// - Every course is Theory or Lab and carries its 100-mark distribution,
///   built from the department's assessment types.
class AssessmentService {
  static final AssessmentService _instance = AssessmentService._internal();
  factory AssessmentService() => _instance;
  AssessmentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const typesCollection = 'assessmentTypes';

  String get _universityId => AppSession().requireUniversityId;

  Query<Map<String, dynamic>> _scoped(String collection) =>
      _firestore.collection(collection).where('universityId', isEqualTo: _universityId);

  /// The department a coordinator is limited to, or null for admins.
  String? get scopeDepartmentId => UniversityAdminService().scopeDepartmentId;

  void _checkDepartment(String departmentId) {
    final scope = scopeDepartmentId;
    if (scope != null && scope != departmentId) {
      throw Exception('You can only manage your own department.');
    }
  }

  void _require(String action) {
    // Courses and assessment types are managed by department coordinators.
    if (!RbacService().can('assessments', action)) {
      throw Exception('Only department coordinators can $action courses and assessment types.');
    }
  }

  Future<Map<String, dynamic>> _department(String departmentId) async {
    final d = (await _firestore.collection('departments').doc(departmentId).get()).data();
    if (d == null || d['universityId'] != _universityId) throw Exception('Department not found in your university.');
    return d;
  }

  // ---------------------------------------------------------------------------
  // Assessment types
  // ---------------------------------------------------------------------------

  Stream<List<AssessmentType>> streamTypes(String departmentId) => _scoped(typesCollection)
      .where('departmentId', isEqualTo: departmentId)
      .snapshots()
      .map((s) => s.docs.map(AssessmentType.fromFirestore).toList()..sort((a, b) => a.name.compareTo(b.name)));

  Future<List<AssessmentType>> typesOf(String departmentId) async {
    final s = await _scoped(typesCollection).where('departmentId', isEqualTo: departmentId).get();
    return s.docs.map(AssessmentType.fromFirestore).toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> _checkUniqueType(String departmentId, String name, {String? exceptId}) async {
    final existing = await typesOf(departmentId);
    if (existing.any((t) => t.id != exceptId && t.name.toLowerCase() == name.toLowerCase())) {
      throw Exception('"$name" already exists in this department.');
    }
  }

  Future<void> createType({required String departmentId, required String name, required String appliesTo}) async {
    _require(RbacAction.create);
    _checkDepartment(departmentId);
    final clean = name.trim();
    if (clean.isEmpty) throw Exception('Enter a name, e.g. "Class Test".');
    final dept = await _department(departmentId);
    await _checkUniqueType(departmentId, clean);
    await _firestore.collection(typesCollection).add({
      'universityId': _universityId,
      'departmentId': departmentId,
      'departmentName': dept['name'],
      'name': clean,
      'appliesTo': appliesTo,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _audit('Created assessment type', '$clean (${dept['name']})', departmentId);
  }

  Future<void> updateType(AssessmentType type, {required String name, required String appliesTo}) async {
    _require(RbacAction.edit);
    _checkDepartment(type.departmentId);
    final clean = name.trim();
    if (clean.isEmpty) throw Exception('Enter a name.');
    await _checkUniqueType(type.departmentId, clean, exceptId: type.id);
    await _firestore.collection(typesCollection).doc(type.id).update({'name': clean, 'appliesTo': appliesTo});
    await _audit('Updated assessment type', clean, type.departmentId);
  }

  Future<void> deleteType(AssessmentType type) async {
    _require(RbacAction.delete);
    _checkDepartment(type.departmentId);
    final courses = await _scoped('courses').where('departmentId', isEqualTo: type.departmentId).get();
    final usedBy = [
      for (final c in courses.docs)
        if (MarkDistribution.fromList(c.data()['distribution']).components.any((x) => x.key == type.id)) c.data()['id'],
    ];
    if (usedBy.isNotEmpty) {
      throw Exception('"${type.name}" is used in ${usedBy.join(', ')}. Remove it from those courses first.');
    }
    await _firestore.collection(typesCollection).doc(type.id).delete();
    await _audit('Deleted assessment type', type.name, type.departmentId);
  }

  // ---------------------------------------------------------------------------
  // Courses with their mark distribution
  // ---------------------------------------------------------------------------

  /// Courses of one department, or all courses (admins) when null.
  Stream<QuerySnapshot<Map<String, dynamic>>> streamCourses({String? departmentId}) {
    final q = _scoped('courses');
    return (departmentId == null ? q : q.where('departmentId', isEqualTo: departmentId)).snapshots();
  }

  /// Creates a course ([docId] null) or updates one.
  Future<void> saveCourse({
    String? docId,
    required String code,
    required String name,
    required String departmentId,
    required String courseType,
    required MarkDistribution distribution,
  }) async {
    _require(docId == null ? RbacAction.create : RbacAction.edit);
    _checkDepartment(departmentId);
    final cleanCode = code.trim();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) throw Exception('Enter the course ID and name.');
    if (!CourseType.all.contains(courseType)) throw Exception('Choose Theory or Lab.');
    final problem = distribution.problem();
    if (problem != null) throw Exception(problem);
    final dept = await _department(departmentId);

    // Every line must be one of this department's assessment types, usable
    // for this course type.
    final types = {for (final t in await typesOf(departmentId)) t.id: t};
    for (final c in distribution.components) {
      final t = types[c.key];
      if (t == null) throw Exception('${c.name} is not an assessment type of ${dept['name']}.');
      if (!AppliesTo.matches(t.appliesTo, courseType)) {
        throw Exception('${t.name} is for ${AppliesTo.label(t.appliesTo).toLowerCase()} courses.');
      }
    }

    final fields = {
      'id': cleanCode,
      'universityId': _universityId,
      'name': cleanName,
      'departmentId': departmentId,
      'departmentName': dept['name'],
      'courseType': courseType,
      'distribution': distribution.toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final clash = await _scoped('courses').where('id', isEqualTo: cleanCode).get();
    if (clash.docs.any((d) => d.id != docId)) throw Exception('A course with the ID "$cleanCode" already exists.');

    if (docId == null) {
      final ref = _firestore.collection('courses').doc('${_universityId}_$cleanCode');
      await ref.set({...fields, 'createdAt': FieldValue.serverTimestamp()});
      await _audit('Created course', '$cleanCode $cleanName', departmentId,
          details: '${CourseType.label(courseType)}; ${distribution.components.map((c) => '${c.name} ${formatMarks(c.marks)}').join(', ')}');
    } else {
      final ref = _firestore.collection('courses').doc(docId);
      final current = (await ref.get()).data();
      if (current == null || current['universityId'] != _universityId) throw Exception('Course not found in your university.');
      final currentDept = current['departmentId'] as String?;
      if (currentDept != null) _checkDepartment(currentDept);
      await ref.update(fields);
      await _audit('Updated course', '$cleanCode $cleanName', departmentId,
          details: '${CourseType.label(courseType)}; ${distribution.components.map((c) => '${c.name} ${formatMarks(c.marks)}').join(', ')}');
    }
  }

  Future<void> deleteCourse(String docId) async {
    _require(RbacAction.delete);
    final ref = _firestore.collection('courses').doc(docId);
    final current = (await ref.get()).data();
    if (current == null || current['universityId'] != _universityId) throw Exception('Course not found in your university.');
    final dept = current['departmentId'] as String?;
    if (dept != null) _checkDepartment(dept);
    if (scopeDepartmentId != null && dept == null) throw Exception('You can only manage your own department.');
    if (await SectionService().courseInUse(docId)) throw Exception('This course has sections. Delete its sections first.');
    await ref.delete();
    await _audit('Deleted course', '${current['id']} ${current['name']}', dept);
  }

  Future<void> _audit(String action, String target, String? departmentId, {String details = ''}) => AuditService().log(
        module: AuditModule.academic,
        action: action,
        target: target,
        details: details,
        departmentId: departmentId,
      );
}
