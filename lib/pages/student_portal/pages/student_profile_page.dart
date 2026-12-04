// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../dashboard/shared/profile_edit.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/student_portal_data.dart';
import '../../../core/session/app_session.dart';
import '../../dashboard/shared/password_dialogs.dart';
import 'package:flutter/services.dart';
import '../../../core/services/guardian_card_service.dart';

class StudentProfilePage extends StatelessWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = StudentPortalScope.of(context).profile;
    final record = StudentPortalScope.of(context).record;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('View your registered student record and academic information.', style: Theme.of(context).textTheme.bodyMedium),
          if (AppSession().userId != null) ...[
            const SizedBox(height: 16),
            if (record.isNotEmpty) ...[
              ProfileCompletionCard(record: record, student: true),
              OutlinedButton.icon(
                onPressed: () => showEditProfileDialog(context, record, student: true),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit my details'),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: () => showChangeMyPasswordDialog(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.lock_reset, size: 18),
              label: const Text('Change Password'),
            ),
          ],
          const SizedBox(height: 32),

          // Header Card
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.accent,
                  child: Text(
                    profile.fullName.isEmpty ? '?' : profile.fullName[0],
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      const SizedBox(height: 4),
                      Text('${profile.studentId} • ${profile.program}', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Academic Status: ${profile.academicStatus}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Personal Details
          _buildSectionCard(
            title: 'Personal & Contact Details',
            children: [
              _buildRow('Full Name', profile.fullName),
              _buildRow('Student ID', profile.studentId),
              _buildRow('Date of Birth', profile.dateOfBirth),
              _buildRow('Email Address', profile.email),
              _buildRow('Phone Number', profile.phone),
              const SizedBox(height: 12),
              _buildRow('Present Address', profile.presentAddress),
              _buildRow('Permanent Address', profile.permanentAddress),
            ],
          ),
          const SizedBox(height: 24),

          // Guardian portal access: the student can pass the code to their guardians.
          _buildSectionCard(
            title: 'Guardian Portal Access',
            children: [
              const Text(
                'Your guardians can follow your progress in the guardian portal with your Student ID and this code. '
                'Share it only with your guardians. If it was shared with someone else, ask your department office for a new one.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 12),
              _GuardianCode(code: profile.guardianCode),
            ],
          ),
          const SizedBox(height: 24),

          // Parental Information
          _buildSectionCard(
            title: 'Parental Information',
            children: [
              const Text("Father's Information", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              _buildRow('Name', profile.fatherName),
              _buildRow('Contact', profile.fatherContact),
              const Divider(height: 32),
              const Text("Mother's Information", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              _buildRow('Name', profile.motherName),
              _buildRow('Contact', profile.motherContact),
            ],
          ),
          const SizedBox(height: 24),

          // Previous Academic
          _buildSectionCard(
            title: 'Previous Academic Records',
            children: [
              const Text("HSC / Equivalent", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              _buildRow('Institution', profile.hscInstitution),
              _buildRow('GPA', profile.hscGpa),
              const Divider(height: 32),
              const Text("SSC / Equivalent", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              _buildRow('Institution', profile.sscInstitution),
              _buildRow('GPA', profile.sscGpa),
            ],
          ),
          const SizedBox(height: 24),

          // Academic Details
          _buildSectionCard(
            title: 'Department & Program Profile',
            children: [
              _buildRow('Department', profile.department),
              _buildRow('Program', profile.program),
              _buildRow('Batch', profile.batch),
              _buildRow('Academic Session', profile.academicSession),
              _buildRow('Current Semester', profile.semester),
              _buildRow('Section', profile.section),
              _buildRow('Admission Date', profile.admissionDate),
            ],
          ),
          const SizedBox(height: 24),

          // Mentoring Details
          _buildSectionCard(
            title: 'Assigned Mentoring',
            children: [
              _buildRow('Assigned Mentor', profile.assignedMentorName),
              _buildRow('Mentor Designation', profile.assignedMentorDesignation),
              _buildRow('Mentor Email', profile.assignedMentorEmail),
              _buildRow('Office Location', profile.assignedMentorOffice),
            ],
          ),
          const SizedBox(height: 24),

          // Read-only info note
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: AppColors.textSecondary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'You can edit your contact details and addresses. Everything else is managed by your university; ask your department office to change it.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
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
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// The guardian access code, hidden until "Show", with a copy button.
class _GuardianCode extends StatefulWidget {
  final String code;
  const _GuardianCode({required this.code});

  @override
  State<_GuardianCode> createState() => _GuardianCodeState();
}

class _GuardianCodeState extends State<_GuardianCode> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    if (widget.code.isEmpty) {
      return const Text('No code yet. Ask your department office to create one.',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600));
    }
    final formatted = GuardianCardService.formatCode(widget.code);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(_shown ? formatted : '••••-••••',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 2, fontFamily: 'monospace')),
        ),
        OutlinedButton(onPressed: () => setState(() => _shown = !_shown), child: Text(_shown ? 'Hide' : 'Show')),
        OutlinedButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: formatted));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardian access code copied.')));
            }
          },
          child: const Text('Copy'),
        ),
      ],
    );
  }
}
