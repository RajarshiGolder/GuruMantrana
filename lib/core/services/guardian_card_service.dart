import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../pages/guardian_guest/models/guardian_models.dart';
import '../models/mentoring_models.dart';
import '../models/section_models.dart';

/// Guardian cards: a read-only, guardian-safe copy of each student's
/// profile, mentor, published grades and completed meetings.
///
/// Guardians do not sign in, so they cannot read the protected student
/// records. Instead each card is stored under a key made from the Student ID
/// and the student's random guardian access code (given to the guardian by
/// the university): a guardian can open a card only by knowing both, the
/// code cannot be guessed, and cards cannot be listed. Staff refresh a card
/// whenever the information on it changes.
class GuardianCardService {
  static final GuardianCardService _instance = GuardianCardService._internal();
  factory GuardianCardService() => _instance;
  GuardianCardService._internal();

  static const collection = 'guardianCards';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Letters and digits that cannot be mistaken for each other (no 0/O, 1/I).
  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const codeLength = 8;

  /// A new random guardian access code (32^8, about a trillion values).
  static String newCode() {
    final rng = Random.secure();
    return List.generate(codeLength, (_) => _codeAlphabet[rng.nextInt(_codeAlphabet.length)]).join();
  }

  /// A typed code without spaces or dashes, in capitals.
  static String normalizeCode(String code) => code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  /// "K7QM4XPA" → "K7QM-4XPA", easier to read out and type.
  static String formatCode(String code) {
    final c = normalizeCode(code);
    return c.length == codeLength ? '${c.substring(0, 4)}-${c.substring(4)}' : c;
  }

  /// The card key for a Student ID and guardian access code.
  static String keyFor(String studentId, String code) =>
      sha256.convert(utf8.encode('${studentId.trim().toUpperCase()}|code:${normalizeCode(code)}')).toString();

  /// Rebuilds the card of a student (or removes it when the student has no
  /// ID or guardian access code). Never throws: a failed refresh must not undo the
  /// action that triggered it.
  Future<void> refresh(String studentDocId) async {
    try {
      final doc = await _firestore.collection('students').doc(studentDocId).get();
      final student = doc.data();
      final stale = await _firestore
          .collection(collection)
          .where('universityId', isEqualTo: student?['universityId'])
          .where('studentDocId', isEqualTo: studentDocId)
          .get();

      final studentId = (student?['studentId'] as String?)?.trim() ?? '';
      final code = (student?['guardianCode'] as String?) ?? '';
      // Archived students have no card.
      final key = student == null || student['archived'] == true || studentId.isEmpty || code.isEmpty ? null : keyFor(studentId, code);

      // Remove cards under an old key (e.g. the ID changed or the code was regenerated).
      for (final card in stale.docs) {
        if (card.id != key) await card.reference.delete();
      }
      if (key == null) return;

      final profile = await _build(doc.id, student!);
      await _firestore.collection(collection).doc(key).set({
        'universityId': student['universityId'],
        'studentDocId': studentDocId,
        'profile': profile.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Guardian card refresh failed for $studentDocId: $e');
    }
  }

  Future<GuardianStudentProfile> _build(String studentDocId, Map<String, dynamic> student) async {
    final universityId = student['universityId'] as String?;
    final university = universityId == null
        ? null
        : (await _firestore.collection('universities').doc(universityId).get()).data();

    final results = await Future.wait([
      _mentor(student['assignedMentorId'] as String?, universityId),
      _grades(studentDocId, universityId),
      _meetings(studentDocId, universityId),
      _notices(studentDocId, universityId),
    ]);

    String text(String key, [String fallback = '-']) {
      final v = student[key];
      return v == null || '$v'.trim().isEmpty ? fallback : '$v';
    }

    return GuardianStudentProfile(
      studentId: text('studentId'),
      fullName: text('fullName', 'Student'),
      universityName: (university?['name'] as String?) ?? '-',
      department: text('department'),
      program: text('program'),
      batch: text('batch'),
      session: text('session'),
      semester: text('currentSemester'),
      academicStatus: text('studentStatus', 'Active'),
      mentor: results[0] as GuardianMentor?,
      grades: results[1] as List<GuardianCourseGrade>,
      meetings: results[2] as List<GuardianMeeting>,
      notices: results[3] as List<GuardianNotice>,
    );
  }

  /// The mentor's last 10 messages to the guardians.
  Future<List<GuardianNotice>> _notices(String studentDocId, String? universityId) async {
    final snap = await _firestore
        .collection('guardianMessages')
        .where('universityId', isEqualTo: universityId)
        .where('studentDocId', isEqualTo: studentDocId)
        .get();
    final list = [
      for (final d in snap.docs)
        GuardianNotice(
          sentAt: (d.data()['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          mentorName: '${d.data()['mentorName'] ?? 'Mentor'}',
          subject: '${d.data()['subject'] ?? ''}',
          body: '${d.data()['body'] ?? ''}',
        ),
    ]..sort((a, b) => b.sentAt.compareTo(a.sentAt));
    return list.take(10).toList();
  }

  Future<GuardianMentor?> _mentor(String? mentorId, String? universityId) async {
    if (mentorId == null || mentorId.isEmpty) return null;
    final d = (await _firestore.collection('users').doc(mentorId).get()).data();
    if (d == null || d['universityId'] != universityId) return null;
    return GuardianMentor(
      name: (d['fullName'] as String?) ?? 'Mentor',
      designation: (d['designation'] as String?) ?? 'Teacher',
      department: (d['department'] as String?) ?? '-',
      email: (d['email'] as String?) ?? '-',
    );
  }

  Future<List<GuardianCourseGrade>> _grades(String studentDocId, String? universityId) async {
    final snap = await _firestore
        .collection('sections')
        .where('universityId', isEqualTo: universityId)
        .where('studentDocIds', arrayContains: studentDocId)
        .get();
    final grades = <GuardianCourseGrade>[];
    for (final doc in snap.docs) {
      final section = CourseSection.fromFirestore(doc);
      final grade = section.grades[studentDocId];
      if (grade == null) continue;
      grades.add(GuardianCourseGrade(
        courseCode: section.courseCode,
        courseName: section.courseName,
        sectionName: section.sectionName,
        session: section.session,
        letter: grade.letter,
        point: grade.point,
      ));
    }
    grades.sort((a, b) => '${a.courseCode}${a.courseName}'.compareTo('${b.courseCode}${b.courseName}'));
    return grades;
  }

  Future<List<GuardianMeeting>> _meetings(String studentDocId, String? universityId) async {
    final snap = await _firestore
        .collection('meetings')
        .where('universityId', isEqualTo: universityId)
        .where('studentDocId', isEqualTo: studentDocId)
        .get();
    return snap.docs
        .map(MentoringMeeting.fromFirestore)
        .where((m) => m.status == MeetingStatus.completed)
        .map((m) => GuardianMeeting(dateTime: m.dateTime, mode: m.mode, title: m.title, agreedActions: m.agreedActions ?? ''))
        .toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }
}
