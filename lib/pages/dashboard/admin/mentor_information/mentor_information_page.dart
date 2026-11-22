// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../../shared/search_field.dart';
import '../../shared/filter_dropdown.dart';

class MentorInformationPage extends StatelessWidget {
  const MentorInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Mentor Information',
            description: 'View mentor profiles, departmental information, and student assignments.',
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = constraints.maxWidth >= 1024 ? 4 : (constraints.maxWidth >= 600 ? 2 : 1);
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 1.8,
                children: const [
                  SummaryStatCard(title: 'Total Mentors', value: '--', icon: Icons.people_outline),
                  SummaryStatCard(title: 'Active Mentors', value: '--', icon: Icons.how_to_reg_outlined),
                  SummaryStatCard(title: 'Assigned Students', value: '--', icon: Icons.assignment_ind_outlined),
                  SummaryStatCard(title: 'Unassigned Students', value: '--', icon: Icons.person_off_outlined),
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
                child: SearchField(hintText: 'Search by mentor name or email...'),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Department', options: ['Computer Science', 'Engineering', 'Business']),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Status', options: ['Active', 'On Leave', 'Inactive']),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const EmptyState(
            icon: Icons.menu_book_outlined,
            message: 'No mentor records found.',
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
