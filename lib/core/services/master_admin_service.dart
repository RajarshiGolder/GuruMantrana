import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_service.dart';
import '../auth/rbac_models.dart';
import '../auth/rbac_service.dart';
import '../session/app_session.dart';
import 'audit_service.dart';

class MasterAdminService {
  static final MasterAdminService _instance = MasterAdminService._internal();
  factory MasterAdminService() => _instance;
  MasterAdminService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createUniversityTenant(Map<String, dynamic> data) async {
    // Login finds users by email, so the University Admin's email must be unique.
    final adminEmail = (data['adminEmail'] as String? ?? '').trim();
    final taken = await _firestore.collection('users').where('email', isEqualTo: adminEmail).limit(1).get();
    if (taken.docs.isNotEmpty) {
      throw Exception('An account with the email "$adminEmail" already exists.');
    }
    final authUid = await AuthService().createLogin(email: adminEmail, password: (data['adminPassword'] as String? ?? ''));

    try {
      final universityDoc = _firestore.collection('universities').doc();
      final universityId = universityDoc.id;

      Timestamp? issueTimestamp;
      if (data['issueDate'] != null) {
        issueTimestamp = Timestamp.fromDate(DateTime.parse(data['issueDate']));
      }
      
      Timestamp? expiryTimestamp;
      if (data['expiryDate'] != null) {
        expiryTimestamp = Timestamp.fromDate(DateTime.parse(data['expiryDate']));
      }

      final universityData = {
        'id': universityId,
        'name': data['universityName'],
        'contactPerson': data['contactPerson'],
        'email': data['email'],
        'phone': data['phone'],
        'address': data['address'],
        'issueDate': issueTimestamp,
        'expiryDate': expiryTimestamp,
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      };
      
      final String adminId = 'uadmin_${DateTime.now().millisecondsSinceEpoch}';

      final adminUserData = {
        'id': adminId,
        'universityId': universityId,
        'fullName': data['adminName'],
        'email': data['adminEmail'],
        'phone': data['adminPhone'],
        'role': 'University Admin',
        'roleId': RbacService.universityAdminId,
        'roleTier': RoleTier.universityOwner.name,
        'authUid': authUid,
        'accountStatus': 'Active',
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      };

      final batch = _firestore.batch();
      
      batch.set(universityDoc, universityData);
      
      final adminDoc = _firestore.collection('users').doc(adminId);
      batch.set(adminDoc, adminUserData);

      await batch.commit();
      await AuthService().linkAccount(authUid, adminId);
      await _audit(
        'Registered university',
        '${data['universityName']}',
        'University Admin: ${data['adminName']} ($adminEmail)',
      );
    } on FirebaseException catch (e) {
      throw Exception('Database Error: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  Stream<QuerySnapshot> streamUniversities() {
    return _firestore
        .collection('universities')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> streamAllUsers() {
    return _firestore.collection('users').snapshots();
  }

  Stream<QuerySnapshot> streamAllStudents() {
    return _firestore.collection('students').snapshots();
  }

  Future<void> evaluateUniversityExpiryStatus(QuerySnapshot snapshot) async {
    final now = DateTime.now();
    final batch = _firestore.batch();
    bool hasUpdates = false;

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] as String?;
      
      // If already Suspended or Expired, skip
      if (status == 'Suspended' || status == 'Expired') continue;

      final expiryTimestamp = data['expiryDate'] as Timestamp?;
      if (expiryTimestamp != null) {
        final expiryDate = expiryTimestamp.toDate();
        if (now.isAfter(expiryDate)) {
          batch.update(doc.reference, {'status': 'Expired'});
          hasUpdates = true;
        }
      }
    }

    if (hasUpdates) {
      await batch.commit();
    }
  }

  /// The University Admin account of a university, if there is one.
  Future<DocumentSnapshot<Map<String, dynamic>>?> universityAdminOf(String universityId) async {
    final snap = await _firestore
        .collection('users')
        .where('universityId', isEqualTo: universityId)
        .where('roleId', isEqualTo: RbacService.universityAdminId)
        .limit(1)
        .get();
    return snap.docs.isEmpty ? null : snap.docs.first;
  }

  /// Gives a university's admin, who has no login yet, a password.
  Future<void> setUniversityAdminPassword(String universityId, String password) async {
    final admin = await universityAdminOf(universityId);
    if (admin == null) throw Exception('This university has no University Admin account.');
    final data = admin.data() ?? const <String, dynamic>{};
    await AuthService().setInitialPassword(admin.reference, data, password);
    await _audit('Set University Admin password', '${data['fullName']} (${data['email']})', await _universityName(universityId));
  }

  /// Records a platform-level action in the Master Admin audit log.
  Future<void> _audit(String action, String target, [String details = '']) {
    return AuditService().log(
      module: AuditModule.universities,
      action: action,
      target: target,
      details: details,
      scopeId: AppSession.platformScopeId,
    );
  }

  Future<String> _universityName(String id) async =>
      ((await _firestore.collection('universities').doc(id).get()).data()?['name'] as String?) ?? id;

  Future<void> updateUniversityStatus(String id, String status) async {
    await _firestore.collection('universities').doc(id).update({'status': status});
    await _audit(status == 'Suspended' ? 'Suspended university' : 'Activated university', await _universityName(id));
  }

  Future<void> reissueUniversitySubscription(String id, int monthsToAdd) async {
    final doc = await _firestore.collection('universities').doc(id).get();
    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    final expiryTimestamp = data['expiryDate'] as Timestamp?;
    final currentExpiry = expiryTimestamp?.toDate() ?? DateTime.now();
    
    // If expired, start extension from today. If active, extend from current expiry.
    final baseDate = currentExpiry.isBefore(DateTime.now()) ? DateTime.now() : currentExpiry;
    final newExpiry = DateTime(baseDate.year, baseDate.month + monthsToAdd, baseDate.day);

    await _firestore.collection('universities').doc(id).update({
      'expiryDate': Timestamp.fromDate(newExpiry),
      'status': 'Active', // Automatically reactivate
    });
    await _audit(
      'Renewed subscription',
      (data['name'] as String?) ?? id,
      '+$monthsToAdd months, now expires ${newExpiry.day}/${newExpiry.month}/${newExpiry.year}',
    );
  }

  /// Every collection that stores university-owned records.
  static const List<String> tenantCollections = [
    'users',
    'students',
    'departments',
    'programs',
    'courses',
    'sessions',
    'roles',
    'notifications',
    'mentorAssignments',
    'reactivationRequests',
    'counsellingRequests',
    'meetings',
    'sections',
  ];

  /// Deletes a university and every record that belongs to it. Tenant data is
  /// removed first, so a failure part-way never leaves orphaned records
  /// without their university.
  Future<void> deleteUniversityTenant(String id) async {
    // Firestore allows at most 500 writes per batch.
    const maxBatchSize = 450;
    final name = await _universityName(id);

    for (final collection in tenantCollections) {
      final snapshot = await _firestore
          .collection(collection)
          .where('universityId', isEqualTo: id)
          .get();

      for (var i = 0; i < snapshot.docs.length; i += maxBatchSize) {
        final batch = _firestore.batch();
        for (final doc in snapshot.docs.skip(i).take(maxBatchSize)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }

    // The university's own audit trail goes with it; the platform log keeps
    // the record that it was deleted.
    await AuditService().deleteScope(id);
    await _firestore.collection('universities').doc(id).delete();
    await _audit('Deleted university', name, 'All university data was removed.');
  }
}
