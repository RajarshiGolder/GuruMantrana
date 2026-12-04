import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/guardian_card_service.dart';
import '../models/guardian_models.dart';

/// Thrown when the student is found but guardian access is not allowed.
class GuardianAccessException implements Exception {
  final String message;
  const GuardianAccessException(this.message);
  @override
  String toString() => message;
}

/// Guardian access: no account. The Student ID and the guardian access code
/// (from the university) form the key of the student's guardian card (see GuardianCardService),
/// which holds only guardian-safe information.
class GuardianGuestService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns the profile when a card exists for this Student ID and access
  /// code, or null when nothing matches. Throws [GuardianAccessException]
  /// when the student's university access is suspended or expired.
  static Future<GuardianStudentProfile?> verifyAndFetchProfile({
    required String studentId,
    required String accessCode,
  }) async {
    if (studentId.trim().isEmpty || GuardianCardService.normalizeCode(accessCode).length != GuardianCardService.codeLength) return null;
    final card = await _firestore
        .collection(GuardianCardService.collection)
        .doc(GuardianCardService.keyFor(studentId, accessCode))
        .get();
    final data = card.data();
    if (data == null || data['profile'] is! Map) return null;

    final universityId = data['universityId'] as String?;
    if (universityId != null) {
      final university = (await _firestore.collection('universities').doc(universityId).get()).data();
      final status = university?['status'] as String?;
      if (university == null) return null;
      if (status == 'Suspended' || status == 'Expired') {
        throw const GuardianAccessException(
          "This student's university does not currently have access to Guru Mantrana. Please contact the university.",
        );
      }
    }
    return guardianProfileFromMap(Map<String, dynamic>.from(data['profile'] as Map));
  }
}
