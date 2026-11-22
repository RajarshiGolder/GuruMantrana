// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/coordinator_demo_data.dart';
import '../models/coordinator_models.dart';

class AssignMentorDialog extends StatefulWidget {
  final CoordinatorStudentModel? preselectedStudent;

  const AssignMentorDialog({
    super.key,
    this.preselectedStudent,
  });

  @override
  State<AssignMentorDialog> createState() => _AssignMentorDialogState();
}

class _AssignMentorDialogState extends State<AssignMentorDialog> {
  final _formKey = GlobalKey<FormState>();
  
  String? _selectedStudentId;
  String? _selectedMentorId;
  final _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.preselectedStudent != null) {
      _selectedStudentId = widget.preselectedStudent!.studentId;
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      if (_selectedStudentId == null || _selectedMentorId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select both student and mentor.')),
        );
        return;
      }
      
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mentor assigned successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 700 ? 540 : screenSize.width * 0.9;

    final selectedStudent = CoordinatorDemoData.students.firstWhere(
      (s) => s.studentId == _selectedStudentId,
      orElse: () => CoordinatorDemoData.students.first,
    );

    final selectedMentor = CoordinatorDemoData.mentors.firstWhere(
      (m) => m.mentorId == _selectedMentorId,
      orElse: () => CoordinatorDemoData.mentors.first,
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Assign Mentor',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      splashRadius: 24,
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 12),

                // Select Student
                const Text('Select Student *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedStudentId,
                  decoration: _inputDecoration('Choose student'),
                  items: CoordinatorDemoData.students.map((s) {
                    final statusText = s.assignedMentorName != null ? '(Current: ${s.assignedMentorName})' : '(Unassigned)';
                    return DropdownMenuItem(
                      value: s.studentId,
                      child: Text('${s.fullName} $statusText', style: const TextStyle(fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedStudentId = val),
                  validator: (v) => v == null ? 'Please select a student' : null,
                ),
                if (_selectedStudentId != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${selectedStudent.program} • ${selectedStudent.semester} • Status: ${selectedStudent.performanceStatus}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Select Mentor
                const Text('Select Target Mentor *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedMentorId,
                  decoration: _inputDecoration('Choose mentor'),
                  items: CoordinatorDemoData.mentors.map((m) {
                    return DropdownMenuItem(
                      value: m.mentorId,
                      child: Text('${m.fullName} [${m.assignedStudentCount}/${m.maxCapacity} Capacity]', style: const TextStyle(fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedMentorId = val),
                  validator: (v) => v == null ? 'Please select a mentor' : null,
                ),
                if (_selectedMentorId != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selectedMentor.assignedStudentCount >= selectedMentor.maxCapacity
                          ? Colors.red.shade50
                          : AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selectedMentor.assignedStudentCount >= selectedMentor.maxCapacity ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                          size: 16,
                          color: selectedMentor.assignedStudentCount >= selectedMentor.maxCapacity ? Colors.red.shade900 : AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Designation: ${selectedMentor.designation} • Status: ${selectedMentor.availability}',
                            style: TextStyle(
                              fontSize: 12,
                              color: selectedMentor.assignedStudentCount >= selectedMentor.maxCapacity ? Colors.red.shade900 : AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Remarks
                const Text('Assignment Remarks (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _remarksController,
                  maxLines: 2,
                  decoration: _inputDecoration('Reason for assignment/reassignment...'),
                ),
                const SizedBox(height: 24),

                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      child: const Text('Confirm Assignment', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
