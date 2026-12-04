/// Personal details people fill in themselves (name, email, ID, role and
/// academic details are set by the university).
enum ProfileKind { phone, address, email, name, date, choice }

class ProfileField {
  final String key;
  final String label;
  final ProfileKind kind;

  /// Can be filled in while empty; after that only the university changes
  /// it. Keeps a student from redirecting messages meant for guardians.
  final bool once;

  /// Counts towards "profile complete".
  final bool counts;
  final List<String> options;

  const ProfileField(this.key, this.label, this.kind, {this.once = false, this.counts = true, this.options = const []});

  bool isFilled(Map<String, dynamic> d) => '${d[key] ?? ''}'.trim().isNotEmpty;
  bool canEdit(Map<String, dynamic> d) => !once || !isFilled(d);
}

class ProfileFields {
  static const staff = [
    ProfileField('phone', 'Phone number', ProfileKind.phone),
    ProfileField('emergencyContact', 'Emergency contact', ProfileKind.phone),
    ProfileField('gender', 'Gender', ProfileKind.choice, once: true, options: ['Male', 'Female']),
    ProfileField('dateOfBirth', 'Date of birth', ProfileKind.date, once: true),
    ProfileField('presentAddress', 'Present address', ProfileKind.address),
    ProfileField('permanentAddress', 'Permanent address', ProfileKind.address),
  ];

  static const student = [
    ProfileField('contactNumber', 'Phone number', ProfileKind.phone),
    ProfileField('dateOfBirth', 'Date of birth', ProfileKind.date, once: true),
    ProfileField('presentAddress', 'Present address', ProfileKind.address),
    ProfileField('permanentAddress', 'Permanent address', ProfileKind.address),
    ProfileField('fatherName', 'Father\'s name', ProfileKind.name, once: true),
    ProfileField('fatherContact', 'Father\'s phone', ProfileKind.phone, once: true),
    ProfileField('fatherEmail', 'Father\'s email', ProfileKind.email, once: true, counts: false),
    ProfileField('motherName', 'Mother\'s name', ProfileKind.name, once: true),
    ProfileField('motherContact', 'Mother\'s phone', ProfileKind.phone, once: true),
    ProfileField('motherEmail', 'Mother\'s email', ProfileKind.email, once: true, counts: false),
  ];

  static List<String> missing(Map<String, dynamic> d, List<ProfileField> fields) =>
      [for (final f in fields) if (f.counts && !f.isFilled(d)) f.label];

  static int percent(Map<String, dynamic> d, List<ProfileField> fields) {
    final counted = fields.where((f) => f.counts);
    return counted.isEmpty ? 100 : (counted.where((f) => f.isFilled(d)).length * 100 / counted.length).floor();
  }
}
