// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../data/coordinator_demo_data.dart';

class MentorManagementPage extends StatefulWidget {
  const MentorManagementPage({super.key});

  @override
  State<MentorManagementPage> createState() => _MentorManagementPageState();
}

class _MentorManagementPageState extends State<MentorManagementPage> {
  String _searchQuery = '';
  String? _selectedAvailability;

  @override
  Widget build(BuildContext context) {
    final mentors = CoordinatorDemoData.mentors;
    final activeMentors = mentors.where((m) => m.employmentStatus == 'Active').length;
    final onLeaveMentors = mentors.where((m) => m.employmentStatus == 'On Leave').length;
    final atCapacityMentors = mentors.where((m) => m.assignedStudentCount >= m.maxCapacity).length;

    final filtered = mentors.where((m) {
      final matchesSearch = _searchQuery.isEmpty ||
          m.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.mentorId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.email.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesAvailability = _selectedAvailability == null || m.availability == _selectedAvailability;
      return matchesSearch && matchesAvailability;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Mentor Management', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('View and monitor mentors belonging to the Computer Science department.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 32),

          // Summary Stats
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
                children: [
                  SummaryStatCard(title: 'Total Mentors', value: '${mentors.length}', icon: Icons.badge_outlined),
                  SummaryStatCard(title: 'Active Mentors', value: '$activeMentors', icon: Icons.how_to_reg_outlined),
                  SummaryStatCard(title: 'Mentors on Leave', value: '$onLeaveMentors', icon: Icons.event_busy_outlined),
                  SummaryStatCard(title: 'Mentors at Capacity', value: '$atCapacityMentors', icon: Icons.warning_amber_rounded),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // Search & Filters
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search mentor name, ID or email...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedAvailability,
                  decoration: InputDecoration(
                    hintText: 'Availability',
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: ['All', 'Available', 'Limited Availability', 'Unavailable'].map((a) {
                    return DropdownMenuItem(value: a == 'All' ? null : a, child: Text(a, style: const TextStyle(fontSize: 14)));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedAvailability = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Mentor Table / Cards
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final mentor = filtered[index];
              final isAtCapacity = mentor.assignedStudentCount >= mentor.maxCapacity;

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.containerBorder),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.accent,
                      child: Text(mentor.fullName[0], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.textPrimary)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(mentor.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              const SizedBox(width: 8),
                              Text('(${mentor.mentorId})', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('${mentor.designation} • ${mentor.email} • ${mentor.phone}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isAtCapacity ? Colors.red.shade50 : AppColors.accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${mentor.assignedStudentCount}/${mentor.maxCapacity} Capacity',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isAtCapacity ? Colors.red.shade900 : AppColors.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('Status: ${mentor.availability}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
