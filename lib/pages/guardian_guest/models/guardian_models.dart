/// What a guardian may see about a student: profile, mentor contact,
/// published course grades and completed mentoring meetings. Contact
/// details, family information, counselling requests and meeting notes are
/// never included.
class GuardianStudentProfile {
  final String studentId;
  final String fullName;
  final String universityName;
  final String department;
  final String program;
  final String batch;
  final String session;
  final String semester;
  final String academicStatus;
  final GuardianMentor? mentor;
  final List<GuardianCourseGrade> grades;
  final List<GuardianMeeting> meetings;

  /// Messages the mentor sent to the guardians (newest first).
  final List<GuardianNotice> notices;

  const GuardianStudentProfile({
    this.notices = const [],
    required this.studentId,
    required this.fullName,
    required this.universityName,
    required this.department,
    required this.program,
    required this.batch,
    required this.session,
    required this.semester,
    required this.academicStatus,
    required this.mentor,
    required this.grades,
    required this.meetings,
  });

  /// The plain average of published grade points, or null with no grades.
  double? get averagePoint =>
      grades.isEmpty ? null : grades.map((g) => g.point).reduce((a, b) => a + b) / grades.length;
}

class GuardianMentor {
  final String name;
  final String designation;
  final String department;
  final String email;

  const GuardianMentor({
    required this.name,
    required this.designation,
    required this.department,
    required this.email,
  });
}

class GuardianCourseGrade {
  final String courseCode;
  final String courseName;
  final String sectionName;
  final String session;
  final String letter;
  final double point;

  const GuardianCourseGrade({
    required this.courseCode,
    required this.courseName,
    required this.sectionName,
    required this.session,
    required this.letter,
    required this.point,
  });
}

class GuardianMeeting {
  final DateTime dateTime;
  final String mode;
  final String title;

  /// What the student and mentor agreed to do (not the mentor's notes).
  final String agreedActions;

  const GuardianMeeting({
    required this.dateTime,
    required this.mode,
    required this.title,
    required this.agreedActions,
  });
}

/// A message from the mentor to the student's guardians.
class GuardianNotice {
  final DateTime sentAt;
  final String mentorName;
  final String subject;
  final String body;

  const GuardianNotice({required this.sentAt, required this.mentorName, required this.subject, required this.body});
}

/// Saving and loading a profile as a guardian card (see GuardianCardService).
extension GuardianProfileStorage on GuardianStudentProfile {
  Map<String, dynamic> toMap() => {
        'studentId': studentId,
        'fullName': fullName,
        'universityName': universityName,
        'department': department,
        'program': program,
        'batch': batch,
        'session': session,
        'semester': semester,
        'academicStatus': academicStatus,
        'mentor': mentor == null
            ? null
            : {
                'name': mentor!.name,
                'designation': mentor!.designation,
                'department': mentor!.department,
                'email': mentor!.email,
              },
        'grades': [
          for (final g in grades)
            {
              'courseCode': g.courseCode,
              'courseName': g.courseName,
              'sectionName': g.sectionName,
              'session': g.session,
              'letter': g.letter,
              'point': g.point,
            },
        ],
        'meetings': [
          for (final m in meetings)
            {
              'dateTime': m.dateTime.millisecondsSinceEpoch,
              'mode': m.mode,
              'title': m.title,
              'agreedActions': m.agreedActions,
            },
        ],
        'notices': [
          for (final n in notices)
            {
              'sentAt': n.sentAt.millisecondsSinceEpoch,
              'mentorName': n.mentorName,
              'subject': n.subject,
              'body': n.body,
            },
        ],
      };
}

GuardianStudentProfile guardianProfileFromMap(Map<String, dynamic> d) {
  String s(String k, [String fallback = '-']) => (d[k] as String?) ?? fallback;
  final mentor = d['mentor'] as Map?;
  return GuardianStudentProfile(
    studentId: s('studentId'),
    fullName: s('fullName', 'Student'),
    universityName: s('universityName'),
    department: s('department'),
    program: s('program'),
    batch: s('batch'),
    session: s('session'),
    semester: s('semester'),
    academicStatus: s('academicStatus', 'Active'),
    mentor: mentor == null
        ? null
        : GuardianMentor(
            name: (mentor['name'] as String?) ?? 'Mentor',
            designation: (mentor['designation'] as String?) ?? 'Teacher',
            department: (mentor['department'] as String?) ?? '-',
            email: (mentor['email'] as String?) ?? '-',
          ),
    grades: [
      for (final g in (d['grades'] as List? ?? const []).whereType<Map>())
        GuardianCourseGrade(
          courseCode: (g['courseCode'] as String?) ?? '',
          courseName: (g['courseName'] as String?) ?? 'Course',
          sectionName: (g['sectionName'] as String?) ?? '',
          session: (g['session'] as String?) ?? '',
          letter: (g['letter'] as String?) ?? '',
          point: (g['point'] as num?)?.toDouble() ?? 0,
        ),
    ],
    meetings: [
      for (final m in (d['meetings'] as List? ?? const []).whereType<Map>())
        GuardianMeeting(
          dateTime: DateTime.fromMillisecondsSinceEpoch((m['dateTime'] as num?)?.toInt() ?? 0),
          mode: (m['mode'] as String?) ?? '',
          title: (m['title'] as String?) ?? 'Mentoring meeting',
          agreedActions: (m['agreedActions'] as String?) ?? '',
        ),
    ],
    notices: [
      for (final n in (d['notices'] as List? ?? const []).whereType<Map>())
        GuardianNotice(
          sentAt: DateTime.fromMillisecondsSinceEpoch((n['sentAt'] as num?)?.toInt() ?? 0),
          mentorName: (n['mentorName'] as String?) ?? 'Mentor',
          subject: (n['subject'] as String?) ?? '',
          body: (n['body'] as String?) ?? '',
        ),
    ],
  );
}
