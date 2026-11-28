class EmployeeProfile {
  final String employeeId;
  final String fullName;
  final String dateOfBirth;
  final String gender;
  final String phoneNumber;
  final String universityEmail;
  final String emergencyContact;
  final String presentAddress;
  final String permanentAddress;
  final String? profilePhotoUrl;
  
  // Employment Info
  final String employeeType; 
  final String designation;
  final String employmentStatus; // 'Active', 'On Leave', 'Retired'
  final String departmentId;
  final List<String> assignedAcademicPrograms;
  final String joiningDate;
  
  // Account Info
  final String? rbacRole;
  final String accountStatus; // 'Active', 'Suspended', 'Pending Activation'

  const EmployeeProfile({
    required this.employeeId,
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    required this.phoneNumber,
    required this.universityEmail,
    required this.emergencyContact,
    required this.presentAddress,
    required this.permanentAddress,
    this.profilePhotoUrl,
    required this.employeeType,
    required this.designation,
    required this.employmentStatus,
    required this.departmentId,
    required this.assignedAcademicPrograms,
    required this.joiningDate,
    this.rbacRole,
    required this.accountStatus,
  });
}
