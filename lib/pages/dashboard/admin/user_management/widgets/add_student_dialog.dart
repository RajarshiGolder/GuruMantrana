// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/services/university_admin_service.dart';
import '../../../../../core/models/department_option.dart';
import '../../../shared/department_dropdown.dart';

class AddStudentDialog extends StatefulWidget {
  const AddStudentDialog({super.key});

  @override
  State<AddStudentDialog> createState() => _AddStudentDialogState();
}

class _AddStudentDialogState extends State<AddStudentDialog> {
  int _currentStep = 0;
  final List<GlobalKey<FormState>> _formKeys = List.generate(6, (index) => GlobalKey<FormState>());

  // Step 0: Personal
  final _studentNameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _contactNumberController = TextEditingController();
  final _emailController = TextEditingController();
  final _presentAddressController = TextEditingController();
  final _permanentAddressController = TextEditingController();
  DateTime? _dateOfBirth;
  bool _sameAsPresentAddress = false;

  // Step 1: Parental
  final _fatherNameController = TextEditingController();
  final _fatherIncomeController = TextEditingController();
  final _fatherContactController = TextEditingController();
  final _fatherEmailController = TextEditingController();
  String? _fatherOccupation;
  final _fatherOccupationOtherController = TextEditingController();

  final _motherNameController = TextEditingController();
  final _motherIncomeController = TextEditingController();
  final _motherContactController = TextEditingController();
  final _motherEmailController = TextEditingController();
  String? _motherOccupation;
  final _motherOccupationOtherController = TextEditingController();

  // Step 2: Department & Program
  String? _department;
  String? _program;
  String? _batch;
  String? _session;
  String? _currentSemester;
  String _studentStatus = 'Active';
  DateTime? _admissionDate;

  // Step 3: Previous Academic
  final _sscInstitutionController = TextEditingController();
  String? _sscBoard;
  String? _sscGroup;
  String? _sscPassingYear;
  final _sscGpaController = TextEditingController();
  final _sscRollController = TextEditingController();
  final _sscRegController = TextEditingController();

  final _hscInstitutionController = TextEditingController();
  String? _hscBoard;
  String? _hscGroup;
  String? _hscPassingYear;
  final _hscGpaController = TextEditingController();
  final _hscRollController = TextEditingController();
  final _hscRegController = TextEditingController();

  // Step 4: Semester-wise Academic (Dynamic list)
  final List<Map<String, dynamic>> _semesters = [];

  // Step 5: Financial Information
  final List<Map<String, dynamic>> _feeSectors = [];
  final List<Map<String, dynamic>> _waivers = [];

  List<DepartmentOption> _departments = [];
  bool _departmentsLoading = true;
  List<String> _programs = [];
  List<String> _sessions = [];
  
  @override
  void initState() {
    super.initState();
    _loadAcademicData();
  }
  
  Future<void> _loadAcademicData() async {
    final depts = await UniversityAdminService().getDepartments();
    final progs = await UniversityAdminService().getAcademicProgramNames();
    final sess = await UniversityAdminService().getAcademicSessionNames();
    if (mounted) {
      setState(() {
        _departments = depts;
        _departmentsLoading = false;
        if (_department == null && depts.length == 1) _department = depts.first.id;
        _programs = progs.isNotEmpty ? progs : ['No Programs Configured'];
        _sessions = sess.isNotEmpty ? sess : ['No Sessions Configured'];
      });
    }
  }

  @override
  void dispose() {
    _studentNameController.dispose();
    _studentIdController.dispose();
    _contactNumberController.dispose();
    _emailController.dispose();
    _presentAddressController.dispose();
    _permanentAddressController.dispose();

    _fatherNameController.dispose();
    _fatherIncomeController.dispose();
    _fatherContactController.dispose();
    _fatherEmailController.dispose();
    _fatherOccupationOtherController.dispose();

    _motherNameController.dispose();
    _motherIncomeController.dispose();
    _motherContactController.dispose();
    _motherEmailController.dispose();
    _motherOccupationOtherController.dispose();

    _sscInstitutionController.dispose();
    _sscGpaController.dispose();
    _sscRollController.dispose();
    _sscRegController.dispose();

    _hscInstitutionController.dispose();
    _hscGpaController.dispose();
    _hscRollController.dispose();
    _hscRegController.dispose();

    for (var sem in _semesters) {
      (sem['creditTaken'] as TextEditingController).dispose();
      (sem['creditCompleted'] as TextEditingController).dispose();
      (sem['coursesCompleted'] as TextEditingController).dispose();
      (sem['sgpa'] as TextEditingController).dispose();
    }
    
    for (var fee in _feeSectors) {
      (fee['totalCharge'] as TextEditingController).dispose();
      (fee['paidAmount'] as TextEditingController).dispose();
    }
    for (var w in _waivers) {
      (w['amount'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  void _nextStep() {
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }

    if (_currentStep == 0 && _dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select Date of Birth.')));
      return;
    }
    
    if (_currentStep == 2 && _admissionDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select Admission Date.')));
      return;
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

  bool _isSubmitting = false;

  /// Turns form rows into plain values for Firestore: text fields become
  /// their text and UI-only keys (like 'expanded') are dropped.
  List<Map<String, dynamic>> _plainRows(List<Map<String, dynamic>> rows) => [
        for (final row in rows)
          {
            for (final e in row.entries)
              if (e.key != 'expanded') e.key: e.value is TextEditingController ? (e.value as TextEditingController).text.trim() : e.value,
          },
      ];

  Future<void> _submitForm() async {
    bool isValid = true;
    if (_formKeys[_currentStep].currentState != null) {
      isValid = _formKeys[_currentStep].currentState!.validate();
    }

    if (isValid) {
      setState(() => _isSubmitting = true);

      try {
        await UniversityAdminService().createStudent({
          'studentName': _studentNameController.text.trim(),
          'studentId': _studentIdController.text.trim(),
          'contactNumber': _contactNumberController.text.trim(),
          'email': _emailController.text.trim(),
          'presentAddress': _presentAddressController.text.trim(),
          'permanentAddress': _permanentAddressController.text.trim(),
          'dateOfBirth': _dateOfBirth?.toIso8601String(),
          
          'fatherName': _fatherNameController.text.trim(),
          'fatherOccupation': _fatherOccupation == 'Other' ? _fatherOccupationOtherController.text.trim() : _fatherOccupation,
          'fatherIncome': _fatherIncomeController.text.trim(),
          'fatherContact': _fatherContactController.text.trim(),
          'fatherEmail': _fatherEmailController.text.trim(),
          
          'motherName': _motherNameController.text.trim(),
          'motherOccupation': _motherOccupation == 'Other' ? _motherOccupationOtherController.text.trim() : _motherOccupation,
          'motherIncome': _motherIncomeController.text.trim(),
          'motherContact': _motherContactController.text.trim(),
          'motherEmail': _motherEmailController.text.trim(),
          
          'departmentId': _department,
          'program': _program,
          'batch': _batch,
          'session': _session,
          'currentSemester': _currentSemester,
          'studentStatus': _studentStatus,
          'admissionDate': _admissionDate?.toIso8601String(),
          
          'sscInstitution': _sscInstitutionController.text.trim(),
          'sscBoard': _sscBoard,
          'sscGroup': _sscGroup,
          'sscPassingYear': _sscPassingYear,
          'sscGpa': _sscGpaController.text.trim(),
          'sscRoll': _sscRollController.text.trim(),
          'sscReg': _sscRegController.text.trim(),
          
          'hscInstitution': _hscInstitutionController.text.trim(),
          'hscBoard': _hscBoard,
          'hscGroup': _hscGroup,
          'hscPassingYear': _hscPassingYear,
          'hscGpa': _hscGpaController.text.trim(),
          'hscRoll': _hscRollController.text.trim(),
          'hscReg': _hscRegController.text.trim(),
          
          'semesters': _plainRows(_semesters),
          'feeSectors': _plainRows(_feeSectors),
          'waivers': _plainRows(_waivers),
        });

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Student "${_studentNameController.text.trim()}" added. They can sign in with their email; the first password is their contact number.'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save student: ${e.toString()}'),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 1000 ? 900 : screenSize.width * 0.95;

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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Add Student Record',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            _buildProgressIndicator(),
            const SizedBox(height: 24),
            
            Flexible(
              child: Form(
                key: _formKeys[_currentStep],
                child: _buildCurrentStep(screenSize.width >= 768),
              ),
            ),
            
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            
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
                      onPressed: _isSubmitting ? null : (_currentStep == 5 ? _submitForm : _nextStep),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isSubmitting && _currentStep == 5
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
                        : Text(_currentStep == 5 ? 'Create Student' : 'Next Step', style: const TextStyle(fontWeight: FontWeight.w600)),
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
    final steps = ['Personal', 'Parental', 'Program', 'Prev. Acad', 'Semesters', 'Financial'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(steps.length, (index) {
          final isCompleted = index < _currentStep;
          final isActive = index == _currentStep;
          
          return Container(
            width: 120, // fixed width for horizontal scroll if on small device
            margin: const EdgeInsets.only(right: 8),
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
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep(bool isWideScreen) {
    switch (_currentStep) {
      case 0: return _buildPersonal(isWideScreen);
      case 1: return _buildParental(isWideScreen);
      case 2: return _buildProgram(isWideScreen);
      case 3: return _buildPrevAcademic(isWideScreen);
      case 4: return _buildSemesterAcademic();
      case 5: return _buildFinancial(isWideScreen);
      default: return const SizedBox.shrink();
    }
  }

  // --- Step 0: Personal ---
  Widget _buildPersonal(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Personal Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image upload requires backend.')));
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
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _buildTextField('Student Name *', _studentNameController, hint: 'e.g. John Doe'),
                    const SizedBox(height: 16),
                    _buildTextField('Student ID *', _studentIdController, hint: 'e.g. STU-2024-001'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Contact Number *', _contactNumberController, hint: '+1 555-0000')),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Email Address * (student login)', _emailController, hint: 'student@university.edu')),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Date of Birth *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2004, 1, 1),
                    firstDate: DateTime(1970),
                    lastDate: DateTime.now().subtract(const Duration(days: 365 * 10)),
                  );
                  if (picked != null) setState(() => _dateOfBirth = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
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
          const SizedBox(height: 24),
          _buildTextField('Present Address *', _presentAddressController, maxLines: 2, hint: 'Street, City, State, ZIP'),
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
            _buildTextField('Permanent Address *', _permanentAddressController, maxLines: 2, hint: 'Street, City, State, ZIP'),
        ],
      ),
    );
  }

  // --- Step 1: Parental ---
  Widget _buildParental(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Parental Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: isWide ? 1 : 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.man, color: AppColors.textSecondary),
                          SizedBox(width: 8),
                          Text("Father's Information", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField('Name *', _fatherNameController),
                      const SizedBox(height: 12),
                      _buildDropdown('Occupation', ['Service', 'Business', 'Retired', 'Other'], _fatherOccupation, (v) => setState(() => _fatherOccupation = v), required: false),
                      if (_fatherOccupation == 'Other') ...[
                        const SizedBox(height: 12),
                        _buildTextField('Specify Occupation', _fatherOccupationOtherController),
                      ],
                      const SizedBox(height: 12),
                      _buildTextField('Monthly Income', _fatherIncomeController, hint: 'e.g. 50000', required: false),
                      const SizedBox(height: 12),
                      _buildTextField('Contact Number *', _fatherContactController),
                      const SizedBox(height: 12),
                      _buildTextField('Email', _fatherEmailController, required: false),
                    ],
                  ),
                ),
              ),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(
                flex: isWide ? 1 : 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.woman, color: AppColors.textSecondary),
                          SizedBox(width: 8),
                          Text("Mother's Information", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField('Name *', _motherNameController),
                      const SizedBox(height: 12),
                      _buildDropdown('Occupation', ['Homemaker', 'Service', 'Business', 'Other'], _motherOccupation, (v) => setState(() => _motherOccupation = v), required: false),
                      if (_motherOccupation == 'Other') ...[
                        const SizedBox(height: 12),
                        _buildTextField('Specify Occupation', _motherOccupationOtherController),
                      ],
                      const SizedBox(height: 12),
                      _buildTextField('Monthly Income', _motherIncomeController, hint: 'e.g. 50000', required: false),
                      const SizedBox(height: 12),
                      _buildTextField('Contact Number *', _motherContactController),
                      const SizedBox(height: 12),
                      _buildTextField('Email', _motherEmailController, required: false),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 2: Program & Dept ---
  Widget _buildProgram(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Department & Program', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: DepartmentDropdown(
                options: _departments,
                value: _department,
                loading: _departmentsLoading,
                decoration: _inputDecoration(''),
                onChanged: (v) => setState(() => _department = v),
              )),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Academic Program *', _programs, _program, (v) => setState(() => _program = v))),
            ],
          ),
          const SizedBox(height: 16),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Batch *', ['2023-2027', '2024-2028', '2025-2029'], _batch, (v) => setState(() => _batch = v))),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Session *', _sessions, _session, (v) => setState(() => _session = v))),
            ],
          ),
          const SizedBox(height: 16),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Current Semester *', ['Semester 1', 'Semester 2', 'Semester 3', 'Semester 4'], _currentSemester, (v) => setState(() => _currentSemester = v))),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 16),
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Student Status *', ['Active', 'On Leave', 'Graduated', 'Suspended'], _studentStatus, (v) => setState(() => _studentStatus = v ?? 'Active'))),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Admission Date *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _admissionDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _admissionDate != null ? '${_admissionDate!.day}/${_admissionDate!.month}/${_admissionDate!.year}' : 'Select Date',
                        style: TextStyle(color: _admissionDate != null ? AppColors.textPrimary : AppColors.textSecondary),
                      ),
                      const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 3: Prev Academic ---
  Widget _buildPrevAcademic(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Previous Academic Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 24),
          
          const Text('SSC / Equivalent', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _buildTextField('Institution Name', _sscInstitutionController, required: false),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Board', ['Dhaka', 'Chattogram', 'Rajshahi', 'Cumilla', 'Jashore', 'Barishal', 'Sylhet', 'Dinajpur', 'Mymensingh', 'Madrasah', 'Technical', 'Other'], _sscBoard, (v) => setState(() => _sscBoard = v), required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Group', ['Science', 'Humanities', 'Business Studies', 'Other'], _sscGroup, (v) => setState(() => _sscGroup = v), required: false)),
            ],
          ),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Passing Year', List.generate(10, (i) => (DateTime.now().year - i).toString()), _sscPassingYear, (v) => setState(() => _sscPassingYear = v), required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('GPA', _sscGpaController, required: false)),
            ],
          ),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Roll Number', _sscRollController, required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Registration Number', _sscRegController, required: false)),
            ],
          ),
          const SizedBox(height: 32),

          const Divider(),
          const SizedBox(height: 24),

          const Text('HSC / Equivalent', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _buildTextField('Institution Name', _hscInstitutionController, required: false),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Board', ['Dhaka', 'Chattogram', 'Rajshahi', 'Cumilla', 'Jashore', 'Barishal', 'Sylhet', 'Dinajpur', 'Mymensingh', 'Madrasah', 'Technical', 'Other'], _hscBoard, (v) => setState(() => _hscBoard = v), required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Group', ['Science', 'Humanities', 'Business Studies', 'Other'], _hscGroup, (v) => setState(() => _hscGroup = v), required: false)),
            ],
          ),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildDropdown('Passing Year', List.generate(10, (i) => (DateTime.now().year - i).toString()), _hscPassingYear, (v) => setState(() => _hscPassingYear = v), required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('GPA', _hscGpaController, required: false)),
            ],
          ),
          const SizedBox(height: 12),
          Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Roll Number', _hscRollController, required: false)),
              if (isWide) const SizedBox(width: 16),
              if (!isWide) const SizedBox(height: 12),
              Expanded(flex: isWide ? 1 : 0, child: _buildTextField('Registration Number', _hscRegController, required: false)),
            ],
          ),
        ],
      ),
    );
  }

  // --- Step 4: Semesters ---
  Widget _buildSemesterAcademic() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Semester-wise Academic Records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _semesters.add({
                      'semesterName': null,
                      'creditTaken': TextEditingController(),
                      'creditCompleted': TextEditingController(),
                      'coursesCompleted': TextEditingController(),
                      'sgpa': TextEditingController(),
                      'expanded': true,
                    });
                  });
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Semester'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_semesters.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12), color: AppColors.background),
              child: const Column(
                children: [
                  Icon(Icons.history_toggle_off_outlined, color: AppColors.textSecondary, size: 32),
                  SizedBox(height: 8),
                  Text('No semester records added yet.', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _semesters.length,
              itemBuilder: (context, index) {
                final sem = _semesters[index];
                final isExpanded = sem['expanded'] as bool;
                final name = sem['semesterName'] as String?;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(name ?? 'New Semester Record', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: !isExpanded && name != null ? Text('SGPA: ${sem['sgpa'].text.isEmpty ? '--' : sem['sgpa'].text} | Credits: ${sem['creditCompleted'].text}') : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () {
                                setState(() => _semesters.removeAt(index));
                              },
                            ),
                            IconButton(
                              icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                              onPressed: () {
                                setState(() => sem['expanded'] = !isExpanded);
                              },
                            ),
                          ],
                        ),
                      ),
                      if (isExpanded)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildDropdown('Semester Name *', ['Semester 1', 'Semester 2', 'Semester 3', 'Semester 4', 'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8'], name, (v) => setState(() => sem['semesterName'] = v)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _buildTextField('Credit Taken *', sem['creditTaken'])),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildTextField('Credit Completed *', sem['creditCompleted'])),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: _buildTextField('Courses Completed *', sem['coursesCompleted'])),
                                  const SizedBox(width: 12),
                                  Expanded(child: _buildTextField('SGPA *', sem['sgpa'])),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // --- Step 5: Financial ---
  Widget _buildFinancial(bool isWide) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Financial Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _feeSectors.add({
                      'sector': null,
                      'totalCharge': TextEditingController(),
                      'paidAmount': TextEditingController(),
                    });
                  });
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Fee Record'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (_feeSectors.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              width: double.infinity,
              decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12), color: AppColors.background),
              child: const Column(
                children: [
                  Icon(Icons.payments_outlined, color: AppColors.textSecondary, size: 32),
                  SizedBox(height: 8),
                  Text('No fee records added yet.', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _feeSectors.length,
              itemBuilder: (context, index) {
                final fee = _feeSectors[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Fee Sector', style: TextStyle(fontWeight: FontWeight.w600)),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => setState(() => _feeSectors.removeAt(index)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildDropdown('Sector Name *', ['Admission Fee', 'Tuition Fee', 'Registration Fee', 'Semester Fee', 'Laboratory Fee', 'Library Fee', 'Examination Fee', 'Other Fees'], fee['sector'], (v) => setState(() => fee['sector'] = v)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildTextField('Total Charge *', fee['totalCharge'])),
                          const SizedBox(width: 12),
                          Expanded(child: _buildTextField('Paid Amount *', fee['paidAmount'])),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Waivers / Scholarships', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _waivers.add({
                      'type': null,
                      'amount': TextEditingController(),
                    });
                  });
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Waiver'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_waivers.isEmpty)
             const Text('No waivers or scholarships recorded.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _waivers.length,
              itemBuilder: (context, index) {
                final w = _waivers[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: _buildDropdown('Type', ['Merit Scholarship', 'Need-based Waiver', 'Sibling Waiver', 'Other'], w['type'], (v) => setState(() => w['type'] = v))),
                      const SizedBox(width: 12),
                      Expanded(flex: 1, child: _buildTextField('Amount', w['amount'])),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => setState(() => _waivers.removeAt(index)),
                      ),
                    ],
                  ),
                );
              }
            ),
        ],
      ),
    );
  }

  // --- Helpers ---
  Widget _buildTextField(String label, TextEditingController controller, {bool required = true, String? hint, int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: _inputDecoration(hint ?? ''),
          validator: required ? (v) => v == null || v.trim().isEmpty ? 'Required field' : null : null,
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, List<String> options, String? value, ValueChanged<String?> onChanged, {bool required = true}) {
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
          items: uniqueOptions.map((o) => DropdownMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 14), overflow: TextOverflow.ellipsis))).toList(),
          onChanged: onChanged,
          isExpanded: true,
          validator: required ? (v) => v == null ? 'Required field' : null : null,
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
