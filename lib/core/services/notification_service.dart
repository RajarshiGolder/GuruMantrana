import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../session/app_session.dart';
import '../data/live_query_cache.dart';

/// One notification for one user.
class AppNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isUnread;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isUnread,
    required this.createdAt,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AppNotification(
      id: doc.id,
      title: (d['title'] as String?) ?? 'Notification',
      message: (d['message'] as String?) ?? '',
      type: (d['type'] as String?) ?? 'general',
      isUnread: (d['isUnread'] as bool?) ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Notification types, used for icons.
class NotificationType {
  static const counselling = 'counselling';
  static const meeting = 'meeting';
  static const assignment = 'assignment';
  static const section = 'section';
  static const grade = 'grade';
  static const maintenance = 'maintenance';
}

/// Sends and reads per-user notifications (collection `notifications`).
///
/// Each document has one recipient user ID, so a user only ever reads their
/// own. Sending never fails the action that triggered it.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const collection = 'notifications';

  /// Sends one notification to each of [recipientUserIds] (blank and
  /// duplicate IDs, and the signed-in user themself, are skipped).
  Future<void> send({
    required Iterable<String?> recipientUserIds,
    required String title,
    required String message,
    required String type,
  }) async {
    final me = AppSession().userId;
    final recipients = recipientUserIds.whereType<String>().where((id) => id.isNotEmpty && id != me).toSet();
    final universityId = AppSession().universityId;
    if (recipients.isEmpty || universityId == null) return;
    try {
      final batch = _firestore.batch();
      for (final id in recipients) {
        batch.set(_firestore.collection(collection).doc(), {
          'universityId': universityId,
          'recipientId': id,
          'title': title,
          'message': message,
          'type': type,
          'isUnread': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Notification send failed: $e');
    }
  }

  /// The signed-in user's notifications, newest first (the latest 50).
  /// Only those 50 are downloaded (index: recipientId + createdAt), and the
  /// query is shared by every page showing the bell.
  Stream<List<AppNotification>> streamMine() {
    final me = AppSession().userId;
    if (me == null) return Stream.value(const []);
    return LiveQueryCache()
        .share(
          'notifications|$me',
          () => _firestore
              .collection(collection)
              .where('recipientId', isEqualTo: me)
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
        )
        .map((snap) => snap.docs.map(AppNotification.fromFirestore).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Future<void> markRead(String id) async {
    await _firestore.collection(collection).doc(id).update({'isUnread': false});
  }

  Future<void> markAllRead() async {
    final me = AppSession().userId;
    if (me == null) return;
    final unread = await _firestore
        .collection(collection)
        .where('recipientId', isEqualTo: me)
        .where('isUnread', isEqualTo: true)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'isUnread': false});
    }
    await batch.commit();
  }
}
