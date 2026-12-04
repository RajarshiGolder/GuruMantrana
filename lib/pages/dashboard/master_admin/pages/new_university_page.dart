// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/phone_field.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/forms/input_checks.dart';
import 'package:mantrana/core/auth/auth_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/master_admin_service.dart';
import '../../shared/admin_page_header.dart';

class NewUniversityPage extends StatefulWidget {
  const NewUniversityPage({super.key});

  @override
  State<NewUniversityPage> createState() => _NewUniversityPageState();
}

class _NewUniversityPageState extends State<NewUniversityPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Section 1: University Details
  final _uniNameController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  
  // Section 2: Service Details
  DateTime? _issueDate;
  String? _subscriptionDuration;
  DateTime? _expiryDate;
  
  // Section 3: Admin Account Handover
  final _adminNameController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPhoneController = TextEditingController();
  final _adminPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _uniNameController.dispose();
    _contactPersonController.dispose();
    _contactEmailController.dispose();
    _contactPhoneController.dispose();
    _addressController.dispose();
    
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _adminPhoneController.dispose();
    _adminPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _calculateExpiryDate() {
    if (_issueDate == null || _subscriptionDuration == null) return;

    int monthsToAdd = 0;
    if (_subscriptionDuration == '6 Months') monthsToAdd = 6;
    if (_subscriptionDuration == '12 Months') monthsToAdd = 12;
    if (_subscriptionDuration == '24 Months') monthsToAdd = 24;

    setState(() {
      _expiryDate = DateTime(_issueDate!.year, _issueDate!.month + monthsToAdd, _issueDate!.day);
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      showWarning(context, formIncomplete);
    } else {
      if (_issueDate == null || _expiryDate == null) {
        showWarning(context, 'Choose the start date and the duration.');
        return;
      }

      if (_adminPasswordController.text != _confirmPasswordController.text) {
        showWarning(context, 'Passwords do not match.');
        return;
      }

      setState(() => _isSubmitting = true);

      try {
        await MasterAdminService().createUniversityTenant({
          'universityName': _uniNameController.text.trim(),
          'contactPerson': _contactPersonController.text.trim(),
          'email': _contactEmailController.text.trim(),
          'phone': BdPhone.save(_contactPhoneController.text),
          'address': _addressController.text.trim(),
          'issueDate': _issueDate?.toIso8601String(),
          'expiryDate': _expiryDate?.toIso8601String(),
          'adminName': _adminNameController.text.trim(),
          'adminEmail': _adminEmailController.text.trim(),
          'adminPhone': BdPhone.save(_adminPhoneController.text),
          'adminPassword': _adminPasswordController.text, // Normally not sent plainly or handled securely
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Success: University Tenant & Admin Account registered securely in Firebase!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          
          // Clear the form fields after successful creation
          _formKey.currentState?.reset();
          setState(() {
            _issueDate = null;
            _expiryDate = null;
            _subscriptionDuration = null;
          });
        }
      } catch (e) {
        if (mounted) {
          showProblem(context, 'Failed to create tenant: ${e.toString()}');
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Register New University',
            description: 'Create a new university tenant and generate its primary University Admin account.',
          ),
          const SizedBox(height: 16),
          
          Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 768;
                return Column(
                  children: [
                    // Section 1: University Information
                    _buildSectionContainer(
                      title: '1. University Information',
                      child: Column(
                        children: [
                          _buildTextField('University Name *', _uniNameController, hint: 'e.g. Guru Mantrana State University'),
                          const SizedBox(height: 16),
                          Flex(
                            direction: isWide ? Axis.horizontal : Axis.vertical,
                            children: [
                              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Contact Person *', _contactPersonController, hint: 'e.g. Dr. Kamal Hossain', check: (v) => Check.name(v, label: 'Contact person'))),
                              if (isWide) const SizedBox(width: 16),
                              if (!isWide) const SizedBox(height: 16),
                              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Official Email *', _contactEmailController, hint: 'admin@university.edu', check: Check.email)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Flex(
                            direction: isWide ? Axis.horizontal : Axis.vertical,
                            children: [
                              Expanded(flex: isWide ? 1 : 0, child: _buildPhone('Phone Number *', _contactPhoneController, required: true)),
                              if (isWide) const SizedBox(width: 16),
                              if (!isWide) const SizedBox(height: 16),
                              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Address', _addressController, hint: 'University campus address', check: (v) => Check.text(v, 'Address', required: false))),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Section 2: Service Subscription
                    _buildSectionContainer(
                      title: '2. Service Subscription',
                      child: Column(
                        children: [
                          Flex(
                            direction: isWide ? Axis.horizontal : Axis.vertical,
                            children: [
                              Expanded(
                                flex: isWide ? 1 : 0,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Service Issue/Start Date *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    InkWell(
                                      onTap: () async {
                                        final picked = await showDatePicker(
                                          context: context,
                                          initialDate: DateTime.now(),
                                          firstDate: DateTime(2020),
                                          lastDate: DateTime.now().add(const Duration(days: 365)),
                                        );
                                        if (picked != null) {
                                          setState(() => _issueDate = picked);
                                          _calculateExpiryDate();
                                        }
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
                                              _issueDate != null ? '${_issueDate!.day}/${_issueDate!.month}/${_issueDate!.year}' : 'Select Date',
                                              style: TextStyle(color: _issueDate != null ? AppColors.textPrimary : AppColors.textSecondary),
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
                                child: _buildDropdown(
                                  'Subscription Duration *', 
                                  ['6 Months', '12 Months', '24 Months'], 
                                  _subscriptionDuration, 
                                  (v) {
                                    setState(() => _subscriptionDuration = v);
                                    _calculateExpiryDate();
                                  }
                                ),
                              ),
                            ],
                          ),
                          if (_expiryDate != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.accent),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline, color: AppColors.textPrimary, size: 20),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Calculated Expiry Date: ${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Section 3: Admin Account Creation
                    _buildSectionContainer(
                      title: '3. University Admin Account',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('This account will be assigned as the single designated University Admin for this tenant.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          const SizedBox(height: 16),
                          Flex(
                            direction: isWide ? Axis.horizontal : Axis.vertical,
                            children: [
                              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Admin Full Name *', _adminNameController, hint: 'e.g. Ayesha Rahman', check: (v) => Check.name(v, label: 'Admin name'))),
                              if (isWide) const SizedBox(width: 16),
                              if (!isWide) const SizedBox(height: 16),
                              Expanded(flex: isWide ? 1 : 0, child: _buildPhone('Phone Number', _adminPhoneController)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildTextField('Email Address *', _adminEmailController, hint: 'uadmin@university.edu', check: Check.email),
                          const SizedBox(height: 16),
                          Flex(
                            direction: isWide ? Axis.horizontal : Axis.vertical,
                            children: [
                              Expanded(
                                flex: isWide ? 1 : 0,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Password *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _adminPasswordController,
                                      obscureText: _obscurePassword,
                                      decoration: _inputDecoration('Enter secure password').copyWith(
                                        suffixIcon: IconButton(
                                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textSecondary, size: 20),
                                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                        ),
                                      ),
                                      validator: (v) => v == null || v.trim().isEmpty ? 'Password is required.' : AuthService.passwordProblem(v),
                                    ),
                                  ],
                                ),
                              ),
                              if (isWide) const SizedBox(width: 16),
                              if (!isWide) const SizedBox(height: 16),
                              Expanded(
                                flex: isWide ? 1 : 0,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Confirm Password *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _confirmPasswordController,
                                      obscureText: _obscurePassword,
                                      decoration: _inputDecoration('Re-enter password'),
                                      validator: (v) => v == null || v.trim().isEmpty ? 'Confirm the password.' : (v != _adminPasswordController.text ? 'Passwords do not match.' : null),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.textPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                          ),
                          child: _isSubmitting 
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(AppColors.textPrimary)))
                            : const Text('Create University & Admin', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionContainer({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.containerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {String? hint, String? Function(String?)? check}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          autovalidateMode: AutovalidateMode.onUnfocus,
          decoration: _inputDecoration(hint ?? '').copyWith(errorMaxLines: 1),
          validator: check ?? (v) => Check.text(v, label.split(' *').first),
        ),
      ],
    );
  }

  Widget _buildPhone(String label, TextEditingController controller, {bool required = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          PhoneField(controller: controller, required: required, decoration: _inputDecoration('')),
        ],
      );

  Widget _buildDropdown(String label, List<String> options, String? value, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          // ignore: deprecated_member_use
          value: value,
          decoration: _inputDecoration('Select $label'),
          items: options.map((o) => DropdownMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 14)))).toList(),
          onChanged: onChanged,
          validator: (v) => v == null ? '${label.split(' *').first} is required.' : null,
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
