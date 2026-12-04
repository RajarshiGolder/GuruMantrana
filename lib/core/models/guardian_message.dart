import 'package:cloud_firestore/cloud_firestore.dart';

/// How a guardian message went out. Until a paid email/SMS provider is
/// connected, messages are sent from the mentor's own email or SMS app and
/// Mantrana keeps the record (and shows it on the guardian card).
class GuardianChannel {
  static const email = 'email';
  static const sms = 'sms';
  static String label(String c) => c == sms ? 'SMS' : 'Email';
}

/// One guardian who will receive a message.
class GuardianContact {
  final String studentDocId;
  final String studentName;
  final String relation; // Father / Mother
  final String name;
  final String address; // email address or phone number

  const GuardianContact({
    required this.studentDocId,
    required this.studentName,
    required this.relation,
    required this.name,
    required this.address,
  });

  Map<String, dynamic> toMap() => {
        'studentDocId': studentDocId,
        'relation': relation,
        'name': name,
        'address': address,
      };
}

/// Pure helpers to pick guardian contacts and build the email / SMS links.
class GuardianContacts {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Keeps digits and a leading +; null when it is not a usable number.
  static String? cleanPhone(Object? raw) {
    final s = '${raw ?? ''}'.trim();
    if (s.isEmpty) return null;
    final plus = s.startsWith('+');
    final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7 || digits.length > 15) return null;
    return plus ? '+$digits' : digits;
  }

  static String? cleanEmail(Object? raw) {
    final s = '${raw ?? ''}'.trim();
    return _email.hasMatch(s) ? s : null;
  }

  /// The contacts of [students] (doc id -> record) for the chosen guardians.
  /// Duplicate addresses (siblings with the same parent) appear once.
  static List<GuardianContact> collect(
    Map<String, Map<String, dynamic>> students, {
    required String channel,
    bool father = true,
    bool mother = true,
  }) {
    final seen = <String>{};
    final out = <GuardianContact>[];
    for (final e in students.entries) {
      for (final (relation, prefix, wanted) in [('Father', 'father', father), ('Mother', 'mother', mother)]) {
        if (!wanted) continue;
        final d = e.value;
        final address = channel == GuardianChannel.sms ? cleanPhone(d['${prefix}Contact']) : cleanEmail(d['${prefix}Email']);
        if (address == null || !seen.add(address.toLowerCase())) continue;
        out.add(GuardianContact(
          studentDocId: e.key,
          studentName: '${d['fullName'] ?? 'Student'}',
          relation: relation,
          name: '${d['${prefix}Name'] ?? ''}'.trim(),
          address: address,
        ));
      }
    }
    return out;
  }

  /// Students in [students] with no usable contact for the chosen guardians.
  static List<String> missing(
    Map<String, Map<String, dynamic>> students, {
    required String channel,
    bool father = true,
    bool mother = true,
  }) {
    final covered = collect(students, channel: channel, father: father, mother: mother).map((c) => c.studentDocId).toSet();
    // A shared parent may be listed under a sibling: check each student alone.
    return [
      for (final e in students.entries)
        if (!covered.contains(e.key) &&
            collect({e.key: e.value}, channel: channel, father: father, mother: mother).isEmpty)
          '${e.value['fullName'] ?? 'Student'}',
    ];
  }

  /// mailto links with everyone in BCC, split so no link is longer than
  /// [maxLength] characters (some mail apps cut long links).
  static List<Uri> mailtoLinks(List<String> emails, {required String subject, required String body, int maxLength = 1800}) {
    final base = 'mailto:?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}&bcc=';
    final links = <Uri>[];
    var batch = <String>[];
    var length = base.length;
    for (final e in emails) {
      final add = Uri.encodeComponent(e).length + 1;
      if (batch.isNotEmpty && length + add > maxLength) {
        links.add(Uri.parse('$base${batch.join(',')}'));
        batch = [];
        length = base.length;
      }
      batch.add(Uri.encodeComponent(e));
      length += add;
    }
    if (batch.isNotEmpty) links.add(Uri.parse('$base${batch.join(',')}'));
    return links;
  }

  /// One sms: link for all numbers (works on Android and iOS phones).
  static Uri smsLink(List<String> phones, {required String body}) =>
      Uri.parse('sms:${phones.join(',')}?body=${Uri.encodeComponent(body)}');

  /// A ready-made message about low performance.
  static String template({required String mentorName, required String university}) =>
      'Dear Guardian,\n\n'
      'I am writing as your child\'s mentor at $university. Their recent academic results are below the expected '
      'level, and I would like to work with you to help them improve. Please encourage them to attend their '
      'classes and mentoring sessions regularly, and feel free to contact me.\n\n'
      'You can follow their progress on the Guru Mantrana guardian page using their Student ID and guardian access code.\n\n'
      'Regards,\n$mentorName';
}

/// A message as stored for one student (shown on the profile and the
/// guardian card).
class GuardianMessage {
  final String id;
  final String studentDocId;
  final String channel;
  final String subject;
  final String body;
  final String mentorName;
  final List<String> recipients;
  final DateTime? sentAt;

  const GuardianMessage({
    required this.id,
    required this.studentDocId,
    required this.channel,
    required this.subject,
    required this.body,
    required this.mentorName,
    required this.recipients,
    this.sentAt,
  });

  factory GuardianMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return GuardianMessage(
      id: doc.id,
      studentDocId: '${d['studentDocId'] ?? ''}',
      channel: '${d['channel'] ?? GuardianChannel.email}',
      subject: '${d['subject'] ?? ''}',
      body: '${d['body'] ?? ''}',
      mentorName: '${d['mentorName'] ?? ''}',
      recipients: [for (final r in (d['recipients'] as List? ?? const []).whereType<Map>()) '${r['relation']}: ${r['address']}'],
      sentAt: (d['sentAt'] as Timestamp?)?.toDate(),
    );
  }
}
