// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/filter_dropdown.dart';
import '../../shared/empty_state.dart';

class CoordinatorReportsPage extends StatelessWidget {
  const CoordinatorReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Department Reports', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Access and generate department-level mentoring and student reports.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Filters & Category Selector
          Wrap(
            spacing: 16.0,
            runSpacing: 16.0,
            children: [
              const SizedBox(
                width: 260,
                child: FilterDropdown(
                  hint: 'Report Category',
                  options: [
                    'Mentor Overview Report',
                    'Student Overview Report',
                    'Mentor Assignment Report',
                    'Mentoring Activity Report',
                    'Counselling Report',
                  ],
                ),
              ),
              const SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Program', options: ['B.Sc. CS', 'B.Sc. SE', 'M.Sc. CS']),
              ),
              const SizedBox(
                width: 200,
                child: FilterDropdown(hint: 'Date Range', options: ['Last 7 Days', 'Last 30 Days', 'This Semester', 'All Time']),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report generated for Computer Science Department.')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.textPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: const Text('Generate Report', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Report Preview Container
          const EmptyState(
            icon: Icons.analytics_outlined,
            message: 'Select report category and filters above, then click "Generate Report" to view department insights.',
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
