// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../shared/summary_stat_card.dart';
import '../../mentor/data/mentor_demo_data.dart';

class MentoringActivitiesPage extends StatefulWidget {
  const MentoringActivitiesPage({super.key});

  @override
  State<MentoringActivitiesPage> createState() => _MentoringActivitiesPageState();
}

class _MentoringActivitiesPageState extends State<MentoringActivitiesPage> {
  String _searchQuery = '';
  String? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final meetings = MentorDemoData.meetings;
    final upcomingCount = meetings.where((m) => m.status == 'Upcoming').length;
    final completedCount = meetings.where((m) => m.status == 'Completed').length;

    final filtered = meetings.where((m) {
      final matchesSearch = _searchQuery.isEmpty ||
          m.studentName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          m.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus = _selectedStatus == null || m.status == _selectedStatus;
      return matchesSearch && matchesStatus;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text('Mentoring Activities', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Monitor department mentoring meetings, records, and follow-up activities.', style: Theme.of(context).textTheme.bodyMedium),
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
                  SummaryStatCard(title: 'Total Meetings', value: '${meetings.length}', icon: Icons.event_note_outlined),
                  SummaryStatCard(title: 'Upcoming Meetings', value: '$upcomingCount', icon: Icons.calendar_today_outlined),
                  SummaryStatCard(title: 'Completed Meetings', value: '$completedCount', icon: Icons.event_available_outlined),
                  const SummaryStatCard(title: 'Pending Follow-ups', value: '1', icon: Icons.pending_actions_outlined),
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
                    hintText: 'Search by student name or meeting title...',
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
                width: 200,
                child: DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _selectedStatus,
                  decoration: InputDecoration(
                    hintText: 'Meeting Status',
                    filled: true,
                    fillColor: AppColors.inputBackground,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  ),
                  items: ['All', 'Upcoming', 'Completed', 'Cancelled'].map((s) {
                    return DropdownMenuItem(value: s == 'All' ? null : s, child: Text(s, style: const TextStyle(fontSize: 14)));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedStatus = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Meeting Activity Table / Cards
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final mtg = filtered[index];
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.containerBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(mtg.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: mtg.status == 'Completed' ? Colors.green.shade50 : AppColors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            mtg.status,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: mtg.status == 'Completed' ? Colors.green.shade900 : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Student: ${mtg.studentName} (${mtg.studentId})', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text('Date: ${mtg.dateTime.day}/${mtg.dateTime.month}/${mtg.dateTime.year} • Mode: ${mtg.mode} • ${mtg.locationOrLink}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    if (mtg.summary != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('Outcome Summary: ${mtg.summary}', style: const TextStyle(fontSize: 12)),
                      ),
                    ],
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
