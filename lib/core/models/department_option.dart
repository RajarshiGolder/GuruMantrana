/// A department as shown in pickers. [id] is the Firestore document ID that
/// users and students store in `departmentId`; [name] is for display only.
class DepartmentOption {
  final String id;
  final String code;
  final String name;

  const DepartmentOption({required this.id, required this.code, required this.name});

  String get label => code.isEmpty ? name : '$name ($code)';
}
