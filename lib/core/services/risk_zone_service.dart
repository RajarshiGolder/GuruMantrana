import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../models/attention.dart';
import '../session/app_session.dart';
import 'attention_service.dart';
import 'audit_service.dart';

/// Risk zones per department (collection `riskZones`), with a university
/// default and the built-in [RiskZones.defaults] as the last fallback.
///
/// Who may change them: the Proctor (any department and the university
/// default); Department Heads and Coordinators (their own department).
class RiskZoneService {
  static final RiskZoneService _instance = RiskZoneService._internal();
  factory RiskZoneService() => _instance;
  RiskZoneService._internal();

  static const collection = 'riskZones';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// universityId -> (departmentId or '' for the default) -> zones.
  final Map<String, Map<String, RiskZones>> _cache = {};

  static String docId(String universityId, String? departmentId) =>
      '${universityId}_${departmentId == null || departmentId.isEmpty ? '_default' : departmentId}';

  Map<String, RiskZones> _fromSnapshot(QuerySnapshot<Map<String, dynamic>> snap) => {
        for (final d in snap.docs) '${d.data()['departmentId'] ?? ''}': RiskZones.fromList(d.data()['zones']),
      };

  /// Loads (once) every zone set of a university.
  Future<Map<String, RiskZones>> _load(String universityId, {bool force = false}) async {
    if (!force && _cache.containsKey(universityId)) return _cache[universityId]!;
    final snap = await _firestore.collection(collection).where('universityId', isEqualTo: universityId).get();
    return _cache[universityId] = _fromSnapshot(snap);
  }

  static RiskZones _pick(Map<String, RiskZones> sets, String? departmentId) =>
      sets[departmentId ?? ''] ?? sets[''] ?? RiskZones.defaults;

  /// The zones that apply to a department (falls back to the university
  /// default, then the built-in zones). Never throws.
  Future<RiskZones> forDepartment(String? departmentId, {String? universityId}) async {
    final uni = universityId ?? AppSession().universityId;
    if (uni == null) return RiskZones.defaults;
    try {
      return _pick(await _load(uni), departmentId);
    } catch (_) {
      return RiskZones.defaults;
    }
  }

  /// Live zone sets of the signed-in user's university.
  Stream<Map<String, RiskZones>> watch() {
    final uni = AppSession().requireUniversityId;
    return _firestore.collection(collection).where('universityId', isEqualTo: uni).snapshots().map((s) {
      return _cache[uni] = _fromSnapshot(s);
    });
  }

  /// Zones from a [watch] map, with the same fallbacks.
  static RiskZones resolve(Map<String, RiskZones> sets, String? departmentId) => _pick(sets, departmentId);

  // ---------------------------------------------------------------------------
  // Editing
  // ---------------------------------------------------------------------------

  bool get _isProctor {
    final rbac = RbacService();
    return rbac.hasRole && (rbac.currentRole.id == RbacService.proctorId || rbac.currentRole.tier == RoleTier.platform);
  }

  /// Whether the signed-in user may open the Risk Zones page.
  bool get canManage => RbacService().hasPermission('riskzones.manage');

  /// Whether they may change the zones of [departmentId] (null = university default).
  bool canEdit(String? departmentId) {
    if (!canManage) return false;
    if (_isProctor) return true;
    return departmentId != null && departmentId.isNotEmpty && departmentId == AppSession().departmentId;
  }

  Future<void> save(String? departmentId, RiskZones zones, {String departmentName = ''}) async {
    if (!canEdit(departmentId)) throw Exception('You can only change the risk zones of your own department.');
    final problems = zones.problems();
    if (problems.isNotEmpty) throw Exception(problems.first);
    final uni = AppSession().requireUniversityId;
    await _firestore.collection(collection).doc(docId(uni, departmentId)).set({
      'universityId': uni,
      'departmentId': (departmentId == null || departmentId.isEmpty) ? null : departmentId,
      'zones': zones.toList(),
      'updatedByName': AppSession().fullName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _cache.remove(uni);
    await AuditService().log(
      module: AuditModule.students,
      action: 'Changed risk zones',
      target: departmentId == null ? 'University default' : (departmentName.isEmpty ? 'Department' : departmentName),
      details: zones.describe(),
      departmentId: departmentId,
    );
  }

  /// Removes a department's own zones so it uses the university default again.
  Future<void> useUniversityDefault(String departmentId, {String departmentName = ''}) async {
    if (!canEdit(departmentId)) throw Exception('You can only change the risk zones of your own department.');
    final uni = AppSession().requireUniversityId;
    await _firestore.collection(collection).doc(docId(uni, departmentId)).delete();
    _cache.remove(uni);
    await AuditService().log(
      module: AuditModule.students,
      action: 'Reset risk zones',
      target: departmentName.isEmpty ? 'Department' : departmentName,
      details: 'Now uses the university default',
      departmentId: departmentId,
    );
  }

  /// Rechecks every student of [departmentId] (all students for the
  /// university default) against the current zones. Students who move into a
  /// worse zone get the usual alerts. Returns how many were rechecked.
  Future<int> recheckStudents(String? departmentId, {void Function(int done, int total)? onProgress}) async {
    if (!canEdit(departmentId)) throw Exception('You can only recheck students of your own department.');
    final uni = AppSession().requireUniversityId;
    _cache.remove(uni);
    var query = _firestore.collection('students').where('universityId', isEqualTo: uni);
    if (departmentId != null) query = query.where('departmentId', isEqualTo: departmentId);
    final docs = (await query.get()).docs.where((d) => d.data()['archived'] != true).toList();
    for (var i = 0; i < docs.length; i++) {
      await AttentionService().refresh(docs[i].id);
      onProgress?.call(i + 1, docs.length);
    }
    return docs.length;
  }
}
