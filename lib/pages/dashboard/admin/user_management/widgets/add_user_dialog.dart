// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class AddUserDialog extends StatefulWidget {
  const AddUserDialog({super.key});

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  // Track current step in the workflow
  int _currentStep = 0;
  
  // Form keys for each step
  final List<GlobalKey<FormState>> _formKeys = List.generate(6, (index) => GlobalKey<FormState>());
  
  // 1. Role Selection
  String? _selectedRole;
  
  // Data controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _designationController = TextEditingController();
  
  // Role specific controllers
  final _mentorIdController = TextEditingController();
  final _capacityController = TextEditingController();
  final _coordinatorIdController = TextEditingController();
  
  String? _selectedGender;
  String? _selectedDepartment;
  String? _employmentStatus = 'Active';
  String? _mentorAvailability = 'Available';
  
  bool _requirePasswordChange = true;
  bool _sendInvitation = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _employeeIdController.dispose();
    _designationController.dispose();
    _mentorIdController.dispose();
    _capacityController.dispose();
    _coordinatorIdController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0 && _selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a role first')),
      );
      return;
    }
    
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }
    
    if (isValid) {
      setState(() {
        if (_currentStep < 5) _currentStep++;
      });
    }
  }

  void _previousStep() {
    setState(() {
      if (_currentStep > 0) _currentStep--;
    });
  }

  void _submitForm() {
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }

    if (isValid) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully created new $_selectedRole account.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size to make the dialog responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 700 ? 600 : screenSize.width * 0.9;
    final double dialogHeight = screenSize.height > 800 ? 680 : screenSize.height * 0.9;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        padding: EdgeInsets.all(screenSize.width < 600 ? 20 : 32),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add System User',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  splashRadius: 24,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 16),
            
            // Progress Header
            _buildStepProgressHeader(),
            const SizedBox(height: 16),
            
            // Step Content
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: _buildCurrentStepWidget(),
              ),
            ),
            
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Navigation Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_currentStep > 0)
                  TextButton.icon(
                    onPressed: _previousStep,
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Back'),
                  )
                else
                  const SizedBox.shrink(),
                  
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 16),
                    if (_currentStep < 5)
                      ElevatedButton(
                        onPressed: _nextStep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.w600)),
                      )
                    else
                      ElevatedButton(
                        onPressed: _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        child: const Text('Create User', style: TextStyle(fontWeight: FontWeight.w600)),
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

  Widget _buildStepProgressHeader() {
    final stepTitles = ['Role', 'Personal Info', 'Professional Info', 'Role Setup', 'Account Setup', 'Review'];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step ${_currentStep + 1} of ${stepTitles.length}: ${stepTitles[_currentStep]}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '${((_currentStep + 1) / stepTitles.length * 100).toInt()}% Completed',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(stepTitles.length, (index) {
            final isCompleted = index < _currentStep;
            final isCurrent = index == _currentStep;
            return Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: index < stepTitles.length - 1 ? 6.0 : 0.0),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? AppColors.accent
                      : (isCompleted ? AppColors.textPrimary : AppColors.border),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCurrentStepWidget() {
    switch (_currentStep) {
      case 0:
        return Form(key: _formKeys[0], child: _buildRoleSelectionStep());
      case 1:
        return Form(key: _formKeys[1], child: _buildPersonalStep());
      case 2:
        return Form(key: _formKeys[2], child: _buildProfessionalStep());
      case 3:
        return Form(key: _formKeys[3], child: _buildRoleSpecificStep());
      case 4:
        return Form(key: _formKeys[4], child: _buildAccountStep());
      case 5:
        return Form(key: _formKeys[5], child: _buildReviewStep());
      default:
        return const SizedBox.shrink();
    }
  }

  // --- Step 1: Role Selection ---
  Widget _buildRoleSelectionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Account Type',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        const Text(
          'Note: To add a Student record, please use the "Add Student" button on the main page. Students do not require system accounts.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 24),
        _RoleCard(
          title: 'Mentor',
          description: 'Faculty members responsible for guiding assigned students.',
          icon: Icons.school_outlined,
          isSelected: _selectedRole == 'Mentor',
          onTap: () => setState(() => _selectedRole = 'Mentor'),
        ),
        const SizedBox(height: 16),
        _RoleCard(
          title: 'Department Coordinator',
          description: 'Administrators managing department-level mentoring operations.',
          icon: Icons.admin_panel_settings_outlined,
          isSelected: _selectedRole == 'Department Coordinator',
          onTap: () => setState(() => _selectedRole = 'Department Coordinator'),
        ),
        const SizedBox(height: 16),
        _RoleCard(
          title: 'University Admin',
          description: 'Top-level administrators managing university-wide configurations.',
          icon: Icons.account_balance_outlined,
          isSelected: _selectedRole == 'University Admin',
          onTap: () => setState(() => _selectedRole = 'University Admin'),
        ),
      ],
    );
  }

  // --- Step 2: Personal Information ---
  Widget _buildPersonalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _buildTextField('First Name', _firstNameController, required: true)),
            const SizedBox(width: 16),
            Expanded(child: _buildTextField('Last Name', _lastNameController, required: true)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildTextField('Contact Email', _emailController, required: true)),
            const SizedBox(width: 16),
            Expanded(child: _buildTextField('Phone Number', _phoneController, required: true)),
          ],
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          'Gender (Optional)', 
          ['Male', 'Female', 'Other', 'Prefer not to say'], 
          _selectedGender,
          (val) => setState(() => _selectedGender = val),
        ),
      ],
    );
  }

  // --- Step 3: Professional Information ---
  Widget _buildProfessionalStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _buildTextField('Employee ID', _employeeIdController, required: true)),
            const SizedBox(width: 16),
            Expanded(child: _buildTextField('Designation', _designationController, required: true)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                'Department', 
                ['Computer Science', 'Engineering', 'Business', 'Arts'], 
                _selectedDepartment,
                (val) => setState(() => _selectedDepartment = val),
                required: _selectedRole != 'University Admin',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDropdown(
                'Employment Status', 
                ['Active', 'On Leave', 'Inactive'], 
                _employmentStatus,
                (val) => setState(() => _employmentStatus = val),
                required: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- Step 4: Role-Specific Information ---
  Widget _buildRoleSpecificStep() {
    if (_selectedRole == 'Mentor') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildTextField('Mentor ID', _mentorIdController, required: true)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('Max Student Capacity', _capacityController)),
            ],
          ),
          const SizedBox(height: 16),
          _buildDropdown(
            'Mentoring Availability',
            ['Available', 'Limited Availability', 'Unavailable'],
            _mentorAvailability,
            (val) => setState(() => _mentorAvailability = val),
          ),
        ],
      );
    }
    
    if (_selectedRole == 'Department Coordinator') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField('Coordinator ID', _coordinatorIdController, required: true),
          const SizedBox(height: 8),
          const Text(
            'Note: Managed department matches the primary department selected in professional info.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      );
    }
    
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Text('No additional role-specific configuration required for University Admin.'),
      ),
    );
  }

  // --- Step 5: Account Configuration ---
  Widget _buildAccountStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Login configuration will use the contact email address automatically.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 24),
        CheckboxListTile(
          title: const Text('Require password change on first login'),
          value: _requirePasswordChange,
          onChanged: (val) => setState(() => _requirePasswordChange = val ?? true),
          activeColor: AppColors.accent,
          checkColor: AppColors.textPrimary,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          title: const Text('Send account invitation email'),
          subtitle: const Text('User will receive a secure link to set their own password.'),
          value: _sendInvitation,
          onChanged: (val) => setState(() => _sendInvitation = val ?? true),
          activeColor: AppColors.accent,
          checkColor: AppColors.textPrimary,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  // --- Step 6: Final Review ---
  Widget _buildReviewStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        _buildReviewRow('Full Name', '${_firstNameController.text} ${_lastNameController.text}'),
        _buildReviewRow('Email', _emailController.text),
        _buildReviewRow('Role', _selectedRole ?? ''),
        _buildReviewRow('Department', _selectedDepartment ?? 'N/A'),
        _buildReviewRow('Employee ID', _employeeIdController.text),
        _buildReviewRow('Status', _employmentStatus ?? 'Active'),
      ],
    );
  }

  Widget _buildReviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }

  // --- Helpers ---
  Widget _buildTextField(String label, TextEditingController controller, {bool required = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${required ? ' *' : ''}',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: _inputDecoration(label),
          validator: required ? (v) => v == null || v.isEmpty ? 'Required field' : null : null,
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? value, ValueChanged<String?> onChanged, {bool required = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${required ? ' *' : ''}',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: value,
          decoration: _inputDecoration(label),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
          onChanged: onChanged,
          validator: required ? (v) => v == null || v.isEmpty ? 'Required field' : null : null,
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

class _RoleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent.withValues(alpha: 0.1) : AppColors.inputBackground,
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
            width: isSelected ? 2.0 : 1.0,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 28, color: isSelected ? AppColors.textPrimary : AppColors.textSecondary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.textPrimary)
            else
              const Icon(Icons.circle_outlined, color: AppColors.border),
          ],
        ),
      ),
    );
  }
}
