import 'package:flutter_test/flutter_test.dart';
import 'package:mantrana/core/models/guardian_message.dart';

void main() {
  final students = {
    's1': {'fullName': 'Rafi', 'fatherEmail': 'dad@example.com', 'motherEmail': 'bad-address', 'fatherContact': '01712-345678', 'motherContact': ''},
    's2': {'fullName': 'Rina', 'fatherEmail': 'DAD@example.com', 'motherEmail': 'mum@example.com', 'motherContact': '+880 1811 222333'},
    's3': {'fullName': 'Tuhin'},
  };

  test('collects valid emails once, for the chosen guardians', () {
    final both = GuardianContacts.collect(students, channel: GuardianChannel.email);
    // s2's father shares s1's father's address (siblings): listed once.
    expect(both.map((c) => c.address), ['dad@example.com', 'mum@example.com']);
    final mothers = GuardianContacts.collect(students, channel: GuardianChannel.email, father: false);
    expect(mothers.map((c) => c.address), ['mum@example.com']);
  });

  test('cleans phone numbers and skips unusable ones', () {
    expect(GuardianContacts.cleanPhone('01712-345678'), '01712345678');
    expect(GuardianContacts.cleanPhone('+880 1811 222333'), '+8801811222333');
    expect(GuardianContacts.cleanPhone('123'), isNull);
    final sms = GuardianContacts.collect(students, channel: GuardianChannel.sms);
    expect(sms.map((c) => c.address), ['01712345678', '+8801811222333']);
  });

  test('lists students with no usable contact', () {
    expect(GuardianContacts.missing(students, channel: GuardianChannel.email), ['Tuhin']);
    // Rina's father is reached through Rafi's record, so she is covered.
    expect(GuardianContacts.missing(students, channel: GuardianChannel.email, mother: false), ['Tuhin']);
  });

  test('splits long BCC lists into several mailto links', () {
    final emails = [for (var i = 0; i < 120; i++) 'guardian$i@example.com'];
    final links = GuardianContacts.mailtoLinks(emails, subject: 'Hello', body: 'Body', maxLength: 1800);
    expect(links.length, greaterThan(1));
    for (final l in links) {
      expect(l.toString().length, lessThanOrEqualTo(1800));
      expect(l.scheme, 'mailto');
    }
    final all = links.expand((l) => l.queryParameters['bcc']!.split(',')).toList();
    expect(all, emails);
  });

  test('sms link carries all numbers and the message', () {
    final uri = GuardianContacts.smsLink(['017', '018'], body: 'Hi there');
    expect(uri.toString(), 'sms:017,018?body=Hi%20there');
  });
}
