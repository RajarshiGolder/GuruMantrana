import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../session/app_session.dart';
import 'audit_service.dart';
import 'notification_service.dart';
import '../data/live_query_cache.dart';

/// Status values of a maintenance request.
class MaintenanceStatus {
  static const open = 'Open';
  static const inProgress = 'In progress';
  static const done = 'Done';
  static const all = [open, inProgress, done];
}

/// One problem reported by a staff member (a broken projector, a network
/// outage in a lab, and so on).
class MaintenanceRequest {
  final String id;
  final String title;
  final String details;
  final String category;
  final String priority;
  final String location;
  final String status;
  final String statusNote;
  final String requestedById;
  final String requestedByName;
  final String requestedByRole;
  final String department;
  final String updatedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MaintenanceRequest({
    required this.id,
    required this.title,
    required this.details,
    required this.category,
    required this.priority,
    required this.location,
    required this.status,
    required this.statusNote,
    required this.requestedById,
    required this.requestedByName,
    required this.requestedByRole,
    required this.department,
    required this.updatedByName,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MaintenanceRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    String s(String k) => (d[k] as String?) ?? '';
    return MaintenanceRequest(
      id: doc.id,
      title: s('title'),
      details: s('details'),
      category: s('category'),
      priority: d['priority'] as String? ?? 'Medium',
      location: s('location'),
      status: d['status'] as String? ?? MaintenanceStatus.open,
      statusNote: s('statusNote'),
      requestedById: s('requestedById'),
      requestedByName: s('requestedByName'),
      requestedByRole: s('requestedByRole'),
      department: s('department'),
      updatedByName: s('updatedByName'),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Maintenance requests (collection `maintenanceRequests`).
///
/// - Anyone with `maintenance.create` logs requests and sees their own.
/// - Anyone with `maintenance.edit` (University Admin, General
///   Administrator) sees every request in the university and updates its
///   status; the requester is notified of each change.
class MaintenanceService {
  static final MaintenanceService _instance = MaintenanceService._internal();
  factory MaintenanceService() => _instance;
  MaintenanceService._internal();

  static const collection = 'maintenanceRequests';
  static const categories = ['Classroom & equipment', 'IT & network', 'Electrical', 'Plumbing', 'Furniture', 'Cleaning', 'Other'];
  static const priorities = ['Low', 'Medium', 'High', 'Urgent'];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get _universityId => AppSession().requireUniversityId;

  /// True when the signed-in user manages every request.
  bool get canManage => RbacService().can('maintenance', RbacAction.edit);
  bool get canCreate => RbacService().can('maintenance', RbacAction.create);

  CollectionReference<Map<String, dynamic>> get _col => _firestore.collection(collection);

  /// Every request in the university for managers, otherwise the user's own.
  Stream<List<MaintenanceRequest>> stream() {
    Query<Map<String, dynamic>> q = _col.where('universityId', isEqualTo: _universityId);
    if (!canManage) {
      final me = AppSession().userId;
      q = q.where('requestedById', isEqualTo: (me == null || me.isEmpty) ? '__no_user__' : me);
    }
    // Shared by every page showing these requests (see LiveQueryCache).
    return LiveQueryCache()
        .share('maintenance|$_universityId|${canManage ? '*' : AppSession().userId}', () => q.snapshots())
        .map((s) => s.docs.map(MaintenanceRequest.fromDoc).toList());
  }

  Future<void> create({
    required String title,
    required String details,
    required String category,
    required String priority,
    String location = '',
  }) async {
    if (!canCreate) throw Exception('You do not have permission to log maintenance requests.');
    final me = AppSession().userId;
    if (me == null || me.isEmpty) throw Exception('Demo accounts cannot log maintenance requests.');
    if (title.trim().isEmpty) throw Exception('Give the request a short title.');
    if (details.trim().isEmpty) throw Exception('Describe the problem.');
    if (!priorities.contains(priority)) throw Exception('Choose a priority.');

    final session = AppSession();
    await _col.add({
      'universityId': _universityId,
      'title': title.trim(),
      'details': details.trim(),
      'category': category,
      'priority': priority,
      'location': location.trim(),
      'status': MaintenanceStatus.open,
      'statusNote': '',
      'requestedById': me,
      'requestedByName': session.fullName,
      'requestedByRole': session.role ?? '',
      'departmentId': session.departmentId,
      'department': session.departmentName ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await AuditService().log(
      module: AuditModule.maintenance,
      action: 'Logged maintenance request',
      target: title.trim(),
      details: '$category • $priority${location.trim().isEmpty ? '' : ' • ${location.trim()}'}',
      departmentId: session.departmentId,
    );
  }

  /// Changes the status of a request (managers only) and tells the requester.
  Future<void> updateStatus(MaintenanceRequest request, String status, {String note = ''}) async {
    if (!canManage) throw Exception('Only the University Admin can update maintenance requests.');
    if (!MaintenanceStatus.all.contains(status)) throw Exception('Unknown status "$status".');
    final ref = _col.doc(request.id);
    final snap = await ref.get();
    if (snap.data()?['universityId'] != _universityId) throw Exception('Request not found in your university.');

    await ref.update({
      'status': status,
      'statusNote': note.trim(),
      'updatedByName': AppSession().fullName,
      'updatedAt': FieldValue.serverTimestamp(),
      'history': FieldValue.arrayUnion([
        {'status': status, 'note': note.trim(), 'by': AppSession().fullName, 'at': Timestamp.now()},
      ]),
    });
    await NotificationService().send(
      recipientUserIds: [request.requestedById],
      title: 'Maintenance request: $status',
      message: '"${request.title}" is now $status.${note.trim().isEmpty ? '' : ' ${note.trim()}'}',
      type: NotificationType.maintenance,
    );
    await AuditService().log(
      module: AuditModule.maintenance,
      action: 'Updated maintenance request',
      target: request.title,
      details: '${request.status} → $status${note.trim().isEmpty ? '' : '. Note: ${note.trim()}'}',
    );
  }
}
