// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/summary_stat_card.dart';
import '../../shared/empty_state.dart';
import '../../shared/search_field.dart';
import '../../shared/filter_dropdown.dart';

class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Maintenance',
            description: 'Review and manage system maintenance requests.',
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
                  SummaryStatCard(title: 'Total Requests', value: '--', icon: Icons.build_circle_outlined),
                  SummaryStatCard(title: 'Pending', value: '--', icon: Icons.pending_actions_outlined),
                  SummaryStatCard(title: 'In Progress', value: '--', icon: Icons.engineering_outlined),
                  SummaryStatCard(title: 'Resolved', value: '--', icon: Icons.check_circle_outline),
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
                child: SearchField(hintText: 'Search by request ID or subject...'),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Status', options: ['Pending', 'In Progress', 'Resolved', 'Rejected']),
              ),
              SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Priority', options: ['Low', 'Medium', 'High', 'Urgent']),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const EmptyState(
            icon: Icons.construction_outlined,
            message: 'No maintenance requests found.',
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
