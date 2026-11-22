class UserProfile {
  final String userId;
  final String fullName;
  final String designation;
  final String role; // 'University Admin', 'Mentor', 'Department Coordinator'
  final String? profileImageUrl;

  const UserProfile({
    required this.userId,
    required this.fullName,
    required this.designation,
    required this.role,
    this.profileImageUrl,
  });
}
