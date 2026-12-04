// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../data/student_portal_data.dart';
import '../widgets/request_counselling_dialog.dart';

class MyMentorPage extends StatelessWidget {
  const MyMentorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final portal = StudentPortalScope.of(context);
    final profile = portal.profile;
    final hasMentor = profile.assignedMentorName != 'Unassigned';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Mentor', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Understand who your assigned mentor is and access official contact channels.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Mentor Card
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.accent,
                      child: Text(
                        profile.assignedMentorName[0],
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(profile.assignedMentorName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          const SizedBox(height: 4),
                          Text('${profile.assignedMentorDesignation} • ${profile.department}', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: hasMentor ? Colors.green.shade50 : Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              hasMentor ? 'Mentoring Status: Assigned' : 'No mentor assigned yet',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: hasMentor ? Colors.green.shade900 : Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(height: 1),
                const SizedBox(height: 20),

                _buildRow('Official Email', profile.assignedMentorEmail),
                _buildRow('Department', profile.assignedMentorOffice),
                _buildRow('Assigned Date', portal.mentorAssignedDate),
                const SizedBox(height: 20),

                // Contact Actions (wrap onto a second line on phones)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        showDialog(context: context, builder: (_) => const RequestCounsellingDialog());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.textPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                      icon: const Icon(Icons.question_answer_outlined, size: 18),
                      label: const Text('Request Counselling', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    OutlinedButton.icon(
                      onPressed: profile.assignedMentorEmail == '—'
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: profile.assignedMentorEmail));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Mentor email copied: ${profile.assignedMentorEmail}')),
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                      icon: const Icon(Icons.email_outlined, size: 18),
                      label: const Text('Copy Mentor Email'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Mentor Guidance / Notes
          const Text('Recent Guidance & Mentoring Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.containerBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.notes, size: 20, color: AppColors.textSecondary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No mentoring notes yet. Notes from your mentoring meetings will appear here.',
                    style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary),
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

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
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
