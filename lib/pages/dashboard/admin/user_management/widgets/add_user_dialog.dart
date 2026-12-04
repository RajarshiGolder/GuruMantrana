// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../shared/phone_field.dart';
import '../../../../../core/config/features.dart';
import '../../../../../core/widgets/notice.dart';
import '../../../../../core/forms/input_checks.dart';
import 'package:flutter/services.dart';
import 'package:mantrana/core/auth/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/auth/rbac_models.dart';
import '../../../../../core/auth/rbac_service.dart';
import '../../../../../core/services/university_admin_service.dart';
import '../../../../../core/models/department_option.dart';
import '../../../shared/department_dropdown.dart';

class AddUserDialog extends StatefulWidget {
  final Map<String, dynamic>? existingAdmin;
  final String? docId;
  final String role; // "Admin Panel Member" or "Employee"

  const AddUserDialog({
    super.key,
    this.existingAdmin,
    this.docId,
    this.role = 'Employee', // Default to employee
  });

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  int _currentStep = 0;
  final List<GlobalKey<FormState>> _formKeys = List.generate(4, (index) => GlobalKey<FormState>());
  
  // Section 1: Personal & Contact
  final _fullNameController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _presentAddressController = TextEditingController();
  final _permanentAddressController = TextEditingController();
  
  DateTime? _dateOfBirth;
  String? _selectedGender;
  bool _sameAsPresentAddress = false;

  // Section 2: Role & Department
  String? _employeeType;
  String? _designation;
  String? _employmentStatus = 'Active';
  String? _department;
  final List<String> _assignedPrograms = [];
  DateTime? _joiningDate;

  // Section 3: Account & Access
  String? _roleId;
  List<RbacRole> _roleOptions = [];

  /// Manage Admins creates admin positions; every other screen creates staff.
  bool get _isAdminForm => widget.role == 'Admin Panel Member';
  String _accountStatus = 'Pending Activation';
  String _activationMethod = 'Email Invitation (Secure)';
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadAcademicData();
    if (widget.existingAdmin != null) {
      final data = widget.existingAdmin!;
      _fullNameController.text = data['fullName'] ?? '';
      _employeeIdController.text = data['employeeId'] ?? '';
      _phoneController.text = BdPhone.local(data['phone']);
      _emailController.text = data['email'] ?? '';
      _emergencyContactController.text = BdPhone.local(data['emergencyContact']);
      _presentAddressController.text = data['presentAddress'] ?? '';
      _permanentAddressController.text = data['permanentAddress'] ?? '';

      _selectedGender = data['gender'];
      _employeeType = data['employeeType'];
      _designation = data['designation'];
      _department = data['departmentId'];
      _employmentStatus = data['employmentStatus'] ?? 'Active';
      _roleId = (data['roleId'] as String?) ??
          (RbacService.systemRoleByName(data['rbacRole'] as String?) ??
                  RbacService.systemRoleByName(data['role'] as String?))
              ?.id;
      _accountStatus = data['accountStatus'] ?? 'Pending Activation';
      _activationMethod = data['activationMethod'] ?? 'Email Invitation (Secure)';

      if (data['dateOfBirth'] != null) {
        _dateOfBirth = (data['dateOfBirth'] as Timestamp).toDate();
      }
      if (data['joiningDate'] != null) {
        _joiningDate = (data['joiningDate'] as Timestamp).toDate();
      }
      
      if (data['assignedPrograms'] != null) {
        _assignedPrograms.addAll(List<String>.from(data['assignedPrograms']));
      }
    }
  }

  Future<void> _loadAcademicData() async {
    final depts = await UniversityAdminService().getDepartments();
    final progs = await UniversityAdminService().getAcademicProgramNames();
    final roles = _isAdminForm
        ? RbacService.systemRolesOfTier(RoleTier.admin)
        : await UniversityAdminService().assignableStaffRoles();
    if (mounted) {
      setState(() {
        _roleOptions = roles;
        _departments = depts;
        _departmentsLoading = false;
        // Older records stored only the department name: match it to its ID.
        final legacyName = widget.existingAdmin?['department'];
        if (_department == null && legacyName != null) {
          _department = depts.where((d) => d.name == legacyName).firstOrNull?.id;
        }
        // Pre-fill when there is only one choice (e.g. a coordinator's own
        // department, or the teacher role).
        if (_department == null && depts.length == 1 && !_isAdminForm) _department = depts.first.id;
        if (_roleId == null && roles.length == 1) _roleId = roles.first.id;
        _programs = progs.isNotEmpty ? progs : ['No Programs Configured'];
      });
    }
  }

  List<DepartmentOption> _departments = [];
  bool _departmentsLoading = true;
  List<String> _programs = [];

  @override
  void dispose() {
    _fullNameController.dispose();
    _employeeIdController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _emergencyContactController.dispose();
    _presentAddressController.dispose();
    _permanentAddressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isSubmitting = false;

  void _nextStep() {
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }
    
    if (_currentStep == 1 && _joiningDate == null) {
      showWarning(context, isValid ? 'Joining date is required.' : formIncomplete);
      return;
    }
    
    if (!isValid) showWarning(context, formIncomplete);
    if (isValid) {
      setState(() {
        if (_currentStep < 3) _currentStep++;
      });
    }
  }

  void _previousStep() {
    setState(() {
      if (_currentStep > 0) _currentStep--;
    });
  }

  Future<void> _submitForm() async {
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }

    if (!isValid) showWarning(context, formIncomplete);
    if (isValid) {
      setState(() {
        _isSubmitting = true;
      });

      try {
        final payload = {
          'fullName': _fullNameController.text.trim(),
          'employeeId': _employeeIdController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': BdPhone.save(_phoneController.text),
          'emergencyContact': BdPhone.save(_emergencyContactController.text),
          'presentAddress': _presentAddressController.text.trim(),
          'permanentAddress': (_sameAsPresentAddress ? _presentAddressController : _permanentAddressController).text.trim(),
          'dateOfBirth': _dateOfBirth?.toIso8601String(),
          'gender': _selectedGender,
          'employeeType': _employeeType,
          'designation': _designation,
          'departmentId': _department,
          'assignedPrograms': _assignedPrograms,
          'employmentStatus': _employmentStatus,
          'joiningDate': _joiningDate?.toIso8601String(),
          'roleId': _roleId,
          'accountStatus': _accountStatus,
          'activationMethod': _activationMethod,
        };

        if (widget.docId == null) {
          payload['password'] = _passwordController.text.trim();
          await UniversityAdminService().createUser(payload);
        } else {
          await UniversityAdminService().updateUser(widget.docId!, payload);
        }

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.docId == null ? '${widget.role} "${_fullNameController.text}" created successfully in Firebase!' : '${widget.role} "${_fullNameController.text}" updated successfully!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          showProblem(context, 'Failed to save user: ${e.toString().replaceFirst('Exception: ', '')}');
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 900 ? 800 : screenSize.width * 0.95;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: dialogWidth,
        constraints: const BoxConstraints(maxHeight: 850),
        padding: EdgeInsets.all(screenSize.width < 600 ? 20 : 32),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add Employee Record',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Progress Indicator
            _buildProgressIndicator(),
            const SizedBox(height: 24),
            
            // Form Content
            Flexible(
              child: Form(
                key: _formKeys[_currentStep],
                child: _buildCurrentStep(screenSize.width >= 768),
              ),
            ),
            
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            
            // Navigation Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _currentStep > 0
                    ? TextButton(
                        onPressed: _previousStep,
                        child: const Text('Back', style: TextStyle(color: AppColors.textSecondary)),
                      )
                    : const SizedBox.shrink(),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : (_currentStep == 3 ? _submitForm : _nextStep),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSubmitting && _currentStep == 3 
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
                          : Text(_currentStep == 3 ? (widget.docId == null ? 'Create Employee' : 'Update Admin') : 'Next Step', style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final steps = ['Personal Info', 'Employment Info', 'Contact Info', 'Account Access'];
    return Row(
      children: List.generate(steps.length, (index) {
        final isCompleted = index < _currentStep;
        final isActive = index == _currentStep;
        
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: isActive || isCompleted ? AppColors.accent : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      steps[index],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        color: isActive || isCompleted ? AppColors.textPrimary : AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (index < steps.length - 1) const SizedBox(width: 8),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCurrentStep(bool isWideScreen) {
    switch (_currentStep) {
      case 0:
        return _buildPersonalInfo(isWideScreen);
      case 1:
        return _buildEmploymentInfo(isWideScreen);
      case 2:
        return _buildContactInfo(isWideScreen);
      case 3:
        return _buildAccountInfo();
      default:
        return const SizedBox.shrink();
    }
  }

  // --- Step 1: Personal Info ---
  Widget _buildPersonalInfo(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Employee Identity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (Features.profilePhotoUpload) Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image upload requires backend connection.')));
                  },
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, color: AppColors.textSecondary, size: 28),
                        SizedBox(height: 8),
                        Text('Add Photo', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
              if (Features.profilePhotoUpload) const SizedBox(width: 24),
              // Main Fields
              Expanded(
                child: Column(
                  children: [
                    _buildTextField('Full Name *', _fullNameController, hint: 'e.g. Dr. Kamal Hossain', check: (v) => Check.name(v, label: 'Full name'), typing: Typing.name),
                    const SizedBox(height: 16),
                    _buildTextField('Employee ID *', _employeeIdController, hint: 'e.g. EMP-2024-101', check: (v) => Check.code(v, label: 'Employee ID')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(
                flex: isWide ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Date of Birth', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(1990, 1, 1),
                          firstDate: DateTime(1940),
                          lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)), // Must be >=18
                        );
                        if (picked != null) setState(() => _dateOfBirth = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _dateOfBirth != null ? '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}' : 'Select Date',
                              style: TextStyle(color: _dateOfBirth != null ? AppColors.textPrimary : AppColors.textSecondary),
                            ),
                            const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(
                flex: isWide ? 1 : 0,
                child: _buildDropdown('Gender', ['Male', 'Female'], _selectedGender, (val) => setState(() => _selectedGender = val), required: false),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 2: Employment Info ---
  Widget _buildEmploymentInfo(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Organizational Placement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          if (widget.role != 'Admin Panel Member') ...[
            Flex(
              direction: isWide ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Employee Type *', ['Faculty / Teacher', 'Department Member / Staff', 'Coordinator', 'Department Head', 'Proctor', 'Admin'], _employeeType, (v) => setState(() => _employeeType = v))),
                if (isWide) const SizedBox(width: 16),
                if (!isWide) const SizedBox(height: 16),
                Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Designation / Rank *', ['Professor', 'Associate Professor', 'Assistant Professor', 'Lecturer', 'Head of Department', 'Proctor', 'Administrative Officer', 'Coordinator'], _designation, (v) => setState(() => _designation = v))),
              ],
            ),
            const SizedBox(height: 16),
            Flex(
              direction: isWide ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(flex: isWide ? 1 : 0, child: DepartmentDropdown(
                  options: _departments,
                  value: _department,
                  loading: _departmentsLoading,
                  // University-wide positions (e.g. Proctor) have no department;
                  // the service still requires one for every other staff role.
                  required: false,
                  decoration: _inputDecoration(''),
                  onChanged: (v) => setState(() => _department = v),
                )),
                if (isWide) const SizedBox(width: 16),
                if (!isWide) const SizedBox(height: 16),
                Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Employment Status *', ['Active', 'On Leave', 'Retired'], _employmentStatus, (v) => setState(() => _employmentStatus = v))),
              ],
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Assigned Academic Programs', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _assignedPrograms.map((p) => Chip(
                          label: Text(p, style: const TextStyle(fontSize: 12)),
                          onDeleted: () => setState(() => _assignedPrograms.remove(p)),
                          backgroundColor: AppColors.accent.withValues(alpha: 0.1),
                          deleteIconColor: AppColors.textPrimary,
                          side: BorderSide.none,
                        )).toList(),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        decoration: const InputDecoration(hintText: 'Add Program', isDense: true, border: InputBorder.none),
                        items: _programs.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                        onChanged: (val) {
                          if (val != null && !_assignedPrograms.contains(val)) {
                            setState(() => _assignedPrograms.add(val));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ] else ...[
            _buildDropdown('Employment Status *', ['Active', 'On Leave', 'Retired'], _employmentStatus, (v) => setState(() => _employmentStatus = v)),
            const SizedBox(height: 16),
          ],
          
          const Text('Joining Date *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (picked != null) setState(() => _joiningDate = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _joiningDate != null ? '${_joiningDate!.day}/${_joiningDate!.month}/${_joiningDate!.year}' : 'Select Date',
                    style: TextStyle(color: _joiningDate != null ? AppColors.textPrimary : AppColors.textSecondary),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 3: Contact Info ---
  Widget _buildContactInfo(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Contact & Residence', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('University Email *', _emailController, hint: 'employee@university.edu', check: Check.email)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(flex: isWide ? 1 : 0, child: _buildPhone('Phone Number', _phoneController)),
            ],
          ),
          const SizedBox(height: 16),
          _buildPhone('Emergency Contact Phone', _emergencyContactController),
          const SizedBox(height: 24),
          
          _buildTextField('Present Address', _presentAddressController, required: false, maxLines: 2, hint: 'House, road, area, district'),
          const SizedBox(height: 12),
          
          Row(
            children: [
              Checkbox(
                value: _sameAsPresentAddress,
                activeColor: AppColors.accent,
                checkColor: AppColors.textPrimary,
                onChanged: (val) {
                  setState(() {
                    _sameAsPresentAddress = val ?? false;
                    if (_sameAsPresentAddress) {
                      _permanentAddressController.text = _presentAddressController.text;
                    } else {
                      _permanentAddressController.clear();
                    }
                  });
                },
              ),
              const Text('Permanent Address is same as Present Address', style: TextStyle(fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          
          if (!_sameAsPresentAddress)
            _buildTextField('Permanent Address', _permanentAddressController, required: false, maxLines: 2, hint: 'House, road, area, district'),
        ],
      ),
    );
  }

  // --- Step 4: Account & Access ---
  Widget _buildAccountInfo() {
    final roles = _roleOptions;
    final selected = roles.any((r) => r.id == _roleId) ? _roleId : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('System Access Control', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Assigning an RBAC role determines this employee\'s system permissions.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accent),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RBAC Role Assignment *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: selected,
                  decoration: _inputDecoration('Select authorized role'),
                  items: roles.map((r) {
                    return DropdownMenuItem(
                      value: r.id,
                      child: Text(r.isSystem ? r.name : '${r.name} (custom position)', style: const TextStyle(fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _roleId = val),
                  validator: (v) => v == null ? 'Role is required.' : null,
                ),
                if (selected != null) ...[
                  const SizedBox(height: 12),
                  const Text('Note: This will grant permissions scoped to the user\'s assigned department.', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                ]
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          _buildDropdown('Account Status', ['Active', 'Pending Activation', 'Suspended'], _accountStatus, (v) => setState(() => _accountStatus = v ?? 'Pending Activation')),
          const SizedBox(height: 16),
          
          _buildDropdown(
            'Activation Method', 
            ['Email Invitation (Secure)', 'Generate Temporary Password'], 
            _activationMethod.isNotEmpty ? _activationMethod : 'Email Invitation (Secure)', 
            (v) => setState(() => _activationMethod = v ?? 'Email Invitation (Secure)')
          ),
          const SizedBox(height: 16),
          
          if (widget.docId == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Temporary Password *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: _inputDecoration('Enter a temporary password for login').copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary, size: 20),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Temporary password is required.' : AuthService.passwordProblem(v.trim()),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // --- Helpers ---
  Widget _buildTextField(String label, TextEditingController controller, {String? hint, int maxLines = 1, bool required = true,
      String? Function(String?)? check, List<TextInputFormatter>? typing}) {
    final name = label.split(' *').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          inputFormatters: typing,
          autovalidateMode: AutovalidateMode.onUnfocus,
          decoration: _inputDecoration(hint ?? '').copyWith(errorMaxLines: 1),
          validator: check ?? (v) => Check.text(v, name, required: required),
        ),
      ],
    );
  }

  Widget _buildPhone(String label, TextEditingController controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          PhoneField(controller: controller, decoration: _inputDecoration('')),
        ],
      );

  Widget _buildDropdown(String label, List<String> options, String? value, ValueChanged<String?> onChanged, {bool required = true}) {
    // Ensure dropdown options are unique. We were accidentally generating duplicate elements if lists had duplicates, 
    // or if the initial value didn't exactly match the type (e.g. Email Invitation)
    final uniqueOptions = options.toSet().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: value != null && uniqueOptions.contains(value) ? value : null,
          decoration: _inputDecoration('Select $label'),
          items: uniqueOptions.map((o) => DropdownMenuItem<String>(value: o, child: Text(o, style: const TextStyle(fontSize: 14)))).toList(),
          onChanged: onChanged,
          validator: (v) => required && v == null ? '${label.split(' *').first} is required.' : null,
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.textPrimary, width: 1.5)),
    );
  }
}
