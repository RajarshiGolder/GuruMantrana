// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../../shared/search_field.dart';
import '../../shared/filter_dropdown.dart';
import 'widgets/add_user_dialog.dart';
import 'widgets/add_student_dialog.dart';

class UserManagementPage extends StatelessWidget {
  const UserManagementPage({super.key});

  void _showAddUserDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AddUserDialog();
      },
    );
  }

  void _showAddStudentDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AddStudentDialog();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 650;
              
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AdminPageHeader(
                      title: 'User Management',
                      description: 'Manage university mentors, department coordinators, and student records.',
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showAddStudentDialog(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.school_outlined, size: 18),
                            label: const Text('Add Student', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddUserDialog(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.textPrimary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.person_add_outlined, size: 18),
                            label: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: AdminPageHeader(
                      title: 'User Management',
                      description: 'Manage university mentors, department coordinators, and student records.',
                    ),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _showAddStudentDialog(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          backgroundColor: AppColors.inputBackground,
                          side: const BorderSide(color: AppColors.containerBorder),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.school_outlined, size: 18),
                        label: const Text('Add Student Record', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showAddUserDialog(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.textPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 3 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 2.0,
                children: const [
                  SummaryStatCard(title: 'Total Mentors', value: '--', icon: Icons.people_outline),
                  SummaryStatCard(title: 'Total Dept Coordinators', value: '--', icon: Icons.admin_panel_settings_outlined),
                  SummaryStatCard(title: 'Total Students', value: '--', icon: Icons.school_outlined),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 16.0,
            runSpacing: 16.0,
            children: const [
              SizedBox(
                width: 300,
                child: SearchField(hintText: 'Search by name or email...'),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Role', options: ['Mentor', 'Dept Coordinator', 'Student']),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Department', options: ['Computer Science', 'Engineering', 'Business']),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const EmptyState(
            icon: Icons.person_search_outlined,
            message: 'No user records found.',
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
