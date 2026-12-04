import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/live_query_cache.dart';
import '../models/profile_fields.dart';
import '../session/app_session.dart';

/// The signed-in user's own personal details.
class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;
  ProfileService._internal();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// The signed-in staff member's or admin's record (null when none).
  Stream<Map<String, dynamic>?> streamMine() {
    final id = AppSession().userId;
    if (id == null) return Stream.value(null);
    return LiveQueryCache().share('profile|$id', () => _firestore.collection('users').doc(id).snapshots()).map((s) => s.data());
  }

  /// Saves the changed details. [current] is the record as shown.
  Future<void> save(Map<String, dynamic> current, Map<String, dynamic> values, {required bool student}) async {
    final fields = student ? ProfileFields.student : ProfileFields.staff;
    final changes = <String, dynamic>{
      for (final f in fields)
        if (values.containsKey(f.key) && f.canEdit(current) && values[f.key] != current[f.key])
          f.key: values[f.key] is DateTime ? Timestamp.fromDate(values[f.key] as DateTime) : values[f.key],
    };
    if (changes.isEmpty) return;
    final userId = AppSession().userId;
    final batch = _firestore.batch();
    final stamp = {'updatedAt': FieldValue.serverTimestamp()};
    if (student) {
      batch.update(_firestore.collection('students').doc(AppSession().studentDocId), {...changes, ...stamp});
      // The login account keeps the same phone number.
      if (changes.containsKey('contactNumber') && userId != null) {
        batch.update(_firestore.collection('users').doc(userId), {'phone': changes['contactNumber'], ...stamp});
      }
    } else {
      batch.update(_firestore.collection('users').doc(userId), {...changes, ...stamp});
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw Exception(e.code == 'permission-denied' ? 'These details could not be saved. Ask your administrator to update them.' : 'Could not save: ${e.message}');
    }
  }
}
