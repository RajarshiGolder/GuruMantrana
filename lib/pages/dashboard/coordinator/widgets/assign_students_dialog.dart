// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/university_admin_service.dart';

/// Assigns a mentor to one or more students. Mentors and students come from
/// Firestore and are limited to the coordinator's department by the service.
class AssignStudentsDialog extends StatefulWidget {
  /// Student to pre-select (Firestore document ID), e.g. from a table row.
  final String? studentDocId;

  const AssignStudentsDialog({super.key, this.studentDocId});

  @override
  State<AssignStudentsDialog> createState() => _AssignStudentsDialogState();
}

class _AssignStudentsDialogState extends State<AssignStudentsDialog> {
  final _service = UniversityAdminService();
  final _remarksController = TextEditingController();
  final Set<String> _selectedStudents = {};
  String? _selectedMentorId;
  String _search = '';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.studentDocId != null) _selectedStudents.add(widget.studentDocId!);
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedMentorId == null || _selectedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a mentor and at least one student.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await _service.assignMentor(
        studentDocIds: _selectedStudents.toList(),
        mentorUserId: _selectedMentorId!,
        remarks: _remarksController.text,
      );
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mentor assigned to ${_selectedStudents.length} student(s).'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double dialogWidth = screenSize.width > 700 ? 560 : screenSize.width * 0.9;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        width: dialogWidth,
        constraints: const BoxConstraints(maxHeight: 720),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.containerBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Assign Mentor', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Mentor *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: _service.streamMentors(),
              builder: (context, snapshot) {
                final mentors = snapshot.data?.docs ?? [];
                final empty = snapshot.hasData && mentors.isEmpty;
                return DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: mentors.any((m) => m.id == _selectedMentorId) ? _selectedMentorId : null,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    !snapshot.hasData
                        ? 'Loading mentors...'
                        : empty
                            ? 'No mentors in your department yet'
                            : 'Select a mentor',
                  ),
                  items: mentors.map((m) {
                    final data = m.data() as Map<String, dynamic>;
                    final designation = data['designation'] as String?;
                    return DropdownMenuItem(
                      value: m.id,
                      child: Text(
                        designation == null ? '${data['fullName']}' : '${data['fullName']} • $designation',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    );
                  }).toList(),
                  onChanged: empty ? null : (v) => setState(() => _selectedMentorId = v),
                );
              },
            ),
            const SizedBox(height: 20),
            Text('Students * (${_selectedStudents.length} selected)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              decoration: _inputDecoration('Search by name or student ID').copyWith(
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
              ),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 260),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: _service.streamStudents(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final students = snapshot.data!.docs.where((d) {
                      if (_search.isEmpty) return true;
                      final data = d.data() as Map<String, dynamic>;
                      return '${data['fullName']} ${data['studentId']}'.toLowerCase().contains(_search);
                    }).toList();
                    if (students.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No students found in your department.', style: TextStyle(color: AppColors.textSecondary)),
                      );
                    }
                    // CheckboxListTile needs a Material ancestor to paint.
                    return Material(
                      type: MaterialType.transparency,
                      child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: students.length,
                      itemBuilder: (context, index) {
                        final doc = students[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final mentor = data['assignedMentorName'] as String?;
                        return CheckboxListTile(
                          dense: true,
                          value: _selectedStudents.contains(doc.id),
                          activeColor: AppColors.accent,
                          checkColor: AppColors.textPrimary,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text('${data['fullName'] ?? 'Unknown'}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          subtitle: Text(
                            'ID: ${data['studentId'] ?? '-'} • ${mentor == null ? 'Unassigned' : 'Mentor: $mentor'}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          onChanged: (checked) => setState(() {
                            if (checked == true) {
                              _selectedStudents.add(doc.id);
                            } else {
                              _selectedStudents.remove(doc.id);
                            }
                          }),
                        );
                      },
                    ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Remarks', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _remarksController,
              maxLines: 2,
              decoration: _inputDecoration('Reason for this assignment (optional)'),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary))
                      : const Text('Assign Mentor', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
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
