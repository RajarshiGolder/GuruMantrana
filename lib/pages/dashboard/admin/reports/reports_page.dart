// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../shared/admin_page_header.dart';
import '../../shared/empty_state.dart';
import '../../shared/filter_dropdown.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminPageHeader(
            title: 'Reports',
            description: 'Review university-wide mentoring statistics and activity reports.',
          ),
          Wrap(
            spacing: 16.0,
            runSpacing: 16.0,
            children: [
              const SizedBox(
                width: 250,
                child: FilterDropdown(
                  hint: 'Report Category', 
                  options: ['Mentor Overview', 'Student Overview', 'Department Overview', 'Mentoring Activity', 'Counselling Activity']
                ),
              ),
              const SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Department', options: ['All Departments', 'Computer Science', 'Engineering']),
              ),
              const SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Date Range', options: ['Last 7 Days', 'Last 30 Days', 'This Semester', 'All Time']),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('University-wide report generated successfully.')),
                  );
                },
                icon: const Icon(Icons.analytics_outlined, size: 20),
                label: const Text('Generate Report'),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const EmptyState(
            icon: Icons.analytics_outlined,
            message: 'Select parameters and generate a report to view insights.',
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
